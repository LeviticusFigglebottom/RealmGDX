class_name ValleyActivityStations
extends Node3D
## Playable Living Valley Interactive RPG Activity Stations (Wave 7).
##
## Spawns 6 grounded, unmistakable 3D voxel-craft RPG Activity Stations around the
## Living Valley Village Green perimeter (strictly non-overlapping with ValleyPillarHub's
## 5 Waystones, village buildings, caravan road, and legacy interact anchors):
##   1. sparring_ring      -> Captain's Tilting Pell & Sparring Ring (CombatFeelDirector)
##   2. travellers_hearth  -> Traveller's Campfire & Cauldron (CampcraftHearthSim)
##   3. guild_strongbox    -> Guild Practice Strongbox & Tripwire Frame (LockpickTrapStealthSim)
##   4. royal_stables      -> Coaching Stables Post & Farrier Anvil (HorsemanshipStablesSim)
##   5. war_council_table  -> Sworn Retinue Banner & Map-Table (CompanionRetinueSim)
##   6. hunters_trailhead  -> Woodland Hunter's Spoor Post (WildlifeEcologySim)
##
## Interactive UiSkin Activity Modal (CanvasLayer):
##   - Opens via proximity + canonical `interact` InputMap action (or open_station(station_id, slot_id))
##   - Closes cleanly via canonical `menu_back` (`Esc`), Close button, or modal mutual exclusion
##   - Exposes 3 live interactive action buttons per station mutating the real underlying simulator,
##     dispatching verified SoundBank 146-SFX on-disk MP3 audio, posting to NoticeFeed & CaptionStrip,
##     and updating live fixed-point $i64 simulator telemetry
##
## Strictly MULTIPLAYER_READY:
##   - Every simulator & station ledger strictly isolated per `slot_id: int` (PlayerSlots)
##   - ZERO player singletons, ZERO raw KEY_* / MOUSE_BUTTON_*, ZERO raw RNG
##   - Lossless $i64 export_state_dict() / import_state_dict() & SHA-256 state_digest()
##     (ZERO var_to_bytes, ZERO store_var, ZERO direct FileAccess writes)
##   - 0-orphan clean teardown via clear_stations().

signal station_opened(slot_id: int, station_id: String)
signal station_closed(slot_id: int, station_id: String)
signal station_action_executed(slot_id: int, station_id: String, action_id: String, receipt: Dictionary)

const ScreenWords := preload("res://ui/kit/screen_words.gd")
const _SkinLib = preload("res://ui/ui_skin.gd")
const _KeyCapKit = preload("res://ui/kit/ui_keycap.gd")

const SCHEMA_FORMAT := "realm_valley_activity_stations/1"
const SCHEMA_VERSION := 1
const INTERACT_RADIUS_M := 3.6
const MAX_SLOT_ID := 120
const SPARRING_DUMMY_OFFSET := 128

## Strictly positive 64-bit domain tag (> 2^53 - 1) exercising lossless $i64 JSON persistence.
const STATION_STATE_TAG := 0x6B00000000000000
## P5 realm decrees at the war-council map-table (DirectiveDesk): a second page of choices.
const DECREES_OPEN := "realm_decrees"
const DECREES_BACK := "decrees_back"
const WAR_STANDS := "war_stands"         # cloud U: "How does the war stand?" (WarStands), on a card of the campaign's
const ENVOYS_OPEN := "envoys"           # cloud U: gifts and pacts (EnvoyDesk), on a card of the campaign's
const DECREE_PREFIX := "decree_"
## Plots against the ruler (PlotDesk, SIM_CONTRACT §20.12): a third page of choices at the map-table.
const PLOTS_OPEN := "realm_plots"
const PLOTS_BACK := "plots_back"
const PLOT_PREFIX := "plot_"
const PLOTS_PAGE := "plots_page:"     # play review item 25: claimant | court | blow
const PLOTS_COURT_EACH := 3          # the court's page: the three most willing to persuade, and to take a gift

const STATION_ORDER: Array[String] = [
	"sparring_ring",
	"travellers_hearth",
	"guild_strongbox",
	"royal_stables",
	"war_council_table",
	"hunters_trailhead",
]

const STATION_SPECS: Array[Dictionary] = [
	{
		"id": "sparring_ring",
		"title": "valley.activity_stations.the_sparring_ring",
		"short_label": "valley.activity_stations.sparring_ring",
		"sim_label": "valley.activity_stations.master_at_arms_directional",
		"voxel": Vector3i(264, 37, 336),
		"accent_hex": "#d99b38",
		"roof_hex": "#6a2824",
		"motto": "valley.activity_stations.a_post_to_strike_a_ring_of",
		"actions": [
			{
				"id": "perfect_parry",
				"label": "valley.activity_stations.n_1_practise_the_parry",
				"hint": "valley.activity_stations.meet_the_swing_as_it_lands_and",
				"cue": "combat_parry",
			},
			{
				"id": "riposte_strike",
				"label": "valley.activity_stations.n_2_practise_the_answer",
				"hint": "valley.activity_stations.a_thrust_into_the_opening_a",
				"cue": "clang_metal",
			},
			{
				"id": "directional_drill",
				"label": "valley.activity_stations.n_3_work_the_post",
				"hint": "valley.activity_stations.high_left_right_and_point_until",
				"cue": "clang_metal",
			},
		],
	},
	{
		"id": "travellers_hearth",
		"title": "valley.activity_stations.the_travellers_hearth",
		"short_label": "valley.activity_stations.travellers_hearth",
		"sim_label": "valley.activity_stations.roadside_hearth_warmth_broth",
		"voxel": Vector3i(230, 37, 424),
		"accent_hex": "#e87830",
		"roof_hex": "#4a3022",
		"motto": "valley.activity_stations.a_ring_of_stones_a_pot_on_a",
		"actions": [
			{
				"id": "stoke_oak",
				"label": "valley.activity_stations.n_1_feed_the_fire",
				"hint": "valley.activity_stations.oak_burns_slow_and_leaves_good",
				"cue": "matter_ignite",
			},
			{
				"id": "brew_pottage",
				"label": "valley.activity_stations.n_2_cook_a_pot_of_venison",
				"hint": "valley.activity_stations.it_keeps_the_cold_out_and_your",
				"cue": "fire_hearth",
			},
			{
				"id": "hone_whetstone",
				"label": "valley.activity_stations.n_3_sharpen_your_blade",
				"hint": "valley.activity_stations.an_oiled_stone_a_steady_hand",
				"cue": "fire_hearth",
			},
		],
	},
	{
		"id": "guild_strongbox",
		"title": "valley.activity_stations.the_guilds_practice_lock",
		"short_label": "valley.activity_stations.guild_strongbox",
		"sim_label": "valley.activity_stations.guild_artificer_5_pin_wardlock",
		"voxel": Vector3i(504, 37, 336),
		"accent_hex": "#7c8ee6",
		"roof_hex": "#2e3554",
		"motto": "valley.activity_stations.the_guild_leaves_it_out_for",
		"actions": [
			{
				"id": "pick_wardlock_pin",
				"label": "valley.activity_stations.n_1_set_the_next_pin",
				"hint": "valley.activity_stations.hold_the_turn_steady_and_lift",
				"cue": "ui_coin_clink",
			},
			{
				"id": "test_spool_tension",
				"label": "valley.activity_stations.n_2_feel_for_a_false_pin",
				"hint": "valley.activity_stations.it_gives_a_little_and_then_it",
				"cue": "door_locked",
			},
			{
				"id": "disarm_crossbow_trap",
				"label": "valley.activity_stations.n_3_disarm_the_crossbow_trap",
				"hint": "valley.activity_stations.find_the_wire_ease_the_latch",
				"cue": "ui_coin_clink",
			},
		],
	},
	{
		"id": "royal_stables",
		"title": "valley.activity_stations.the_coaching_stables",
		"short_label": "valley.activity_stations.royal_stables",
		"sim_label": "valley.activity_stations.master_farrier_warhorse_forge",
		"voxel": Vector3i(518, 37, 420),
		"accent_hex": "#c47a46",
		"roof_hex": "#543824",
		"motto": "valley.activity_stations.straw_warm_breath_and_a_farrier",
		"actions": [
			{
				"id": "groom_destrier",
				"label": "valley.activity_stations.n_1_groom_the_warhorse",
				"hint": "valley.activity_stations.a_horse_remembers_who_brushed",
				"cue": "step_dirt_1",
			},
			{
				"id": "fit_winter_calkins",
				"label": "valley.activity_stations.n_2_fit_winter_shoes",
				"hint": "valley.activity_stations.studded_iron_for_snow_and_mud",
				"cue": "clang_metal",
			},
			{
				"id": "test_charge_gait",
				"label": "valley.activity_stations.n_3_ride_at_the_ring",
				"hint": "valley.activity_stations.lance_down_full_gallop_eyes",
				"cue": "step_dirt_1",
			},
		],
	},
	{
		"id": "war_council_table",
		"title": "valley.activity_stations.the_war_council_table",
		"short_label": "valley.activity_stations.war_council_table",
		"sim_label": "valley.activity_stations.retinue_standard_formations",
		"voxel": Vector3i(286, 37, 266),
		"accent_hex": "#c44b45",
		"roof_hex": "#5a2422",
		"motto": "valley.activity_stations.a_map_held_down_with_daggers",
		"actions": [
			{
				"id": "cycle_formation",
				"label": "valley.activity_stations.n_1_change_the_bands_formation",
				"hint": "valley.activity_stations.shield_wall_wedge_or_crescent",
				"cue": "ui_notice_chime",
			},
			{
				"id": "sound_rally_horn",
				"label": "valley.activity_stations.n_2_sound_the_rally_horn",
				"hint": "valley.activity_stations.it_puts_heart_into_those_sworn",
				"cue": "ui_notice_chime",
			},
			{
				"id": "campfire_banter",
				"label": "valley.activity_stations.n_3_sit_with_your_companions",
				"hint": "valley.activity_stations.hear_how_they_are_and_what_they",
				"cue": "ui_notice_chime",
			},
		],
	},
	{
		"id": "hunters_trailhead",
		"title": "valley.activity_stations.the_hunters_trailhead",
		"short_label": "valley.activity_stations.hunters_trailhead",
		"sim_label": "valley.activity_stations.woodland_tracker_spoor_wind",
		"voxel": Vector3i(480, 37, 266),
		"accent_hex": "#58b068",
		"roof_hex": "#284d30",
		"motto": "valley.activity_stations.tracks_in_the_mud_tallies_cut",
		"actions": [
			{
				"id": "inspect_spoor",
				"label": "valley.activity_stations.n_1_read_the_tracks",
				"hint": "valley.activity_stations.stag_wolf_and_how_long_ago",
				"cue": "step_grass",
			},
			{
				"id": "check_wind_scent",
				"label": "valley.activity_stations.n_2_test_the_wind",
				"hint": "valley.activity_stations.learn_which_way_your_scent",
				"cue": "step_grass",
			},
			{
				"id": "survey_food_web",
				"label": "valley.activity_stations.n_3_count_herds_and_packs",
				"hint": "valley.activity_stations.how_much_game_there_is_and_how",
				"cue": "step_grass",
			},
		],
	},
]

## Actions a journey does not offer (QA audit 4 item 5). The farrier's winter shoes cost "24 silver" of a purse nobody
## holds and went on a horse nobody rides: the player's own horse (ValleyMounts) wears no shoe and no going asks for one,
## so there is nothing real to sell. The simulator keeps them for the node on its own.
const NOT_IN_A_JOURNEY: Array[String] = ["fit_winter_calkins"]

## What practice at a station takes and teaches in a journey (S12: the cards said so, and nothing changed). minutes: on
## the one clock, through ValleySkillLessons (the path a shift and a grooming take). use: a blow at the post, recorded by
## WeaponSkills as one on a training dummy, whose own limits hold. source: a use of the skill book, once a day per bound.
const PRACTICE: Dictionary = {
	"perfect_parry": {"minutes": 20, "use": "parry"},
	"riposte_strike": {"minutes": 20, "use": "riposte"},
	"directional_drill": {"minutes": 20, "use": "light_hit"},
	"pick_wardlock_pin": {"minutes": 10, "bound": "pin", "source": "practice:pin"},
	"test_spool_tension": {"minutes": 10, "bound": "feel", "source": "practice:feel"},
	"disarm_crossbow_trap": {"minutes": 20, "bound": "trap", "source": "practice:trap"},
	"test_charge_gait": {"minutes": 30, "bound": "ring", "source": "riding:ring"},
}

const FORMATION_CYCLE: Array[String] = ["shield_wall", "wedge_charge", "ambush_crescent"]
const SPARRING_ARCS: Array[String] = ["HIGH", "LEFT", "RIGHT", "THRUST"]  # l10n: ok (the arcs of a blow, ids)
const SPARRING_WEAPONS: Array[String] = ["blade", "polearm", "blunt"]

var world_seed: int = 4242
var default_slot: int = 0

## Live underlying Wave 6 / Wave 7 simulators (100% real canonical RefCounted instances).
var combat_sim: CombatFeelDirector = null
var campcraft_sim: CampcraftHearthSim = null
var stealth_sim: LockpickTrapStealthSim = null
var horsemanship_sim: HorsemanshipStablesSim = null
var retinue_sim: CompanionRetinueSim = null
var wildlife_sim: WildlifeEcologySim = null

## Optional scene bindings (never static / singleton).
## Play review item 25: which page of the plots page each slot reads (claimant | court | blow); presentation, not saved.
var _plot_page: Dictionary = {}
var _session: ValleySession = null
var _sound_bank: SoundBank = null
var _audio_bridge: WorldAudioBridge = null
var _caption_strip: CaptionStrip = null
var _orchestrator: WorldHudOrchestrator = null

## Station placement & visual tree state.
var _stations: Array[Dictionary] = []
var _by_id: Dictionary = {}
var _visual_nodes: Array[Node3D] = []

## Per-slot isolated state & telemetry (slot_id: int -> Dictionary).
var _slot_states: Dictionary = {}
var _total_actions: int = 0
var _last_action_receipt: Dictionary = {}

## Interactive UiSkin Activity Modal (CanvasLayer).
## This system's modal is the shared right-side interaction card (res://ui/interaction_card_presenter.gd).
var _presenter: InteractionCardPresenter = null
## The card the modal is shown on, for tools and tests that walk its text (null before the first open).
var _modal_layer: Node = null

var _active_station_id: String = ""
var _active_slot_id: int = 0
var _modal_open: bool = false
var _modal_skin_id: String = "hearthfolk"
var _text_scale: float = 1.0
var _vp_connected: bool = false


func _init(p_seed: int = 4242) -> void:
	var zzt := Time.get_ticks_usec()
	world_seed = p_seed
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd _init:318")
	_ensure_simulators()


func _ready() -> void:
	var zzt := Time.get_ticks_usec()
	name = "ValleyActivityStations"
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd _ready:323")
	_ensure_simulators()
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd _ready:324")
	_ensure_modal_built()
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd _ready:325")
	var vp := get_viewport()
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd _ready:326")
	if vp != null and not vp.size_changed.is_connected(_on_viewport_resized):
		vp.size_changed.connect(_on_viewport_resized)
		_vp_connected = true


func _exit_tree() -> void:
	var zzt := Time.get_ticks_usec()
	clear_stations()


# ==============================================================================
# Lifecycle, Bindings & Clean 0-Orphan Teardown
# ==============================================================================

func _ensure_simulators() -> void:
	var zzt := Time.get_ticks_usec()
	if combat_sim == null:
		combat_sim = CombatFeelDirector.new(world_seed + 101)
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd _ensure_simulators:342")
	if campcraft_sim == null:
		campcraft_sim = CampcraftHearthSim.new(world_seed + 202)
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd _ensure_simulators:344")
	if stealth_sim == null:
		stealth_sim = LockpickTrapStealthSim.new(world_seed + 303)
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd _ensure_simulators:346")
	if horsemanship_sim == null:
		horsemanship_sim = HorsemanshipStablesSim.new(world_seed + 404)
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd _ensure_simulators:348")
	if retinue_sim == null:
		retinue_sim = CompanionRetinueSim.new(world_seed + 505)
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd _ensure_simulators:350")
	if wildlife_sim == null:
		wildlife_sim = WildlifeEcologySim.new(world_seed + 606)


## Binds live LivingValley scene services cleanly (zero singletons; strictly slot-aware).
func bind_context(ctx: Dictionary) -> void:
	var zzt := Time.get_ticks_usec()
	if ctx.has("world_seed") and int(ctx["world_seed"]) > 0:
		var new_seed := int(ctx["world_seed"])
		if new_seed != world_seed and _total_actions == 0 and _slot_states.is_empty():
			world_seed = new_seed
			combat_sim = null
			campcraft_sim = null
			stealth_sim = null
			horsemanship_sim = null
			retinue_sim = null
			wildlife_sim = null
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd bind_context:366")
	_ensure_simulators()

	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd bind_context:368")
	if ctx.has("local_slot"):
		default_slot = clampi(int(ctx["local_slot"]), 0, MAX_SLOT_ID)
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd bind_context:370")
	if ctx.get("session") is ValleySession:
		_session = ctx["session"] as ValleySession
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd bind_context:372")
	if ctx.get("sound_bank") is SoundBank:
		_sound_bank = ctx["sound_bank"] as SoundBank
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd bind_context:374")
	if ctx.get("audio_bridge") is WorldAudioBridge:
		_audio_bridge = ctx["audio_bridge"] as WorldAudioBridge
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd bind_context:376")
	if ctx.get("caption_strip") is CaptionStrip:
		_caption_strip = ctx["caption_strip"] as CaptionStrip
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd bind_context:378")
	if ctx.get("hud_orchestrator") is WorldHudOrchestrator:
		_orchestrator = ctx["hud_orchestrator"] as WorldHudOrchestrator
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd bind_context:380")
	if ctx.has("skin_id"):
		var sk := String(ctx["skin_id"]).strip_edges().to_lower()
		if sk != "":
			_modal_skin_id = sk

	# The default slot's stations are laid before sound and captions join: setup receipts ("Pitched Drystone
	# Windbreak & Hearth Ring (net warmth ..)") are not captions for the player (P4 ui).
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd bind_context:387")
	ensure_slot_initialized(default_slot)

	# Wire SoundBank & CaptionStrip into simulators that support direct binding.
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd bind_context:390")
	if _sound_bank != null and is_instance_valid(_sound_bank):
		combat_sim.attach_sound_bank(_sound_bank)
		campcraft_sim.attach_sound_bank(_sound_bank)
		stealth_sim.attach_sound_bank(_sound_bank)
		horsemanship_sim.attach_sound_bank(_sound_bank)
	# In a journey the simulators' own captions stay off the screen (perform_station_action hushes the bank as well): they
	# speak in pins, torque and metres a second. What happened is said once, in the station's own plain line.
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd bind_context:397")
	if _session == null and _caption_strip != null and is_instance_valid(_caption_strip):
		combat_sim.attach_caption_strip(default_slot, _caption_strip)
		campcraft_sim.attach_caption_strip(default_slot, _caption_strip)
		stealth_sim.attach_caption_strip(default_slot, _caption_strip)
		horsemanship_sim.attach_caption_strip(default_slot, _caption_strip)
		retinue_sim.attach_caption_strip(default_slot, _caption_strip)


func _clear_visual_nodes() -> void:
	var zzt := Time.get_ticks_usec()
	for n: Node3D in _visual_nodes:
		if is_instance_valid(n):
			if n.get_parent() != null:
				n.get_parent().remove_child(n)
			n.free()
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd _clear_visual_nodes:411")
	_visual_nodes.clear()
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd _clear_visual_nodes:412")
	_stations.clear()
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd _clear_visual_nodes:413")
	_by_id.clear()


## Full idempotent teardown leaving 0 leaked orphan nodes and 0 dangling audio hooks.
func clear_stations() -> void:
	var zzt := Time.get_ticks_usec()
	_modal_open = false
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd clear_stations:419")
	_active_station_id = ""
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd clear_stations:420")
	if _vp_connected:
		var vp := get_viewport()
		if vp != null and vp.size_changed.is_connected(_on_viewport_resized):
			vp.size_changed.disconnect(_on_viewport_resized)
		_vp_connected = false

	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd clear_stations:426")
	if combat_sim != null:
		combat_sim.detach_audio()
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd clear_stations:428")
	if campcraft_sim != null:
		campcraft_sim.detach_audio()
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd clear_stations:430")
	if stealth_sim != null:
		stealth_sim.detach_audio()
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd clear_stations:432")
	if horsemanship_sim != null:
		horsemanship_sim.detach_audio()
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd clear_stations:434")
	if retinue_sim != null:
		for sl_v: Variant in _slot_states.keys():
			retinue_sim.detach_caption_strip(int(sl_v))

	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd clear_stations:438")
	_clear_visual_nodes()

	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd clear_stations:440")
	if _presenter != null and is_instance_valid(_presenter):
		if _presenter.get_parent() != null:
			_presenter.get_parent().remove_child(_presenter)
		_presenter.free()
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd clear_stations:444")
	_presenter = null
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd clear_stations:445")
	_modal_layer = null

	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd clear_stations:447")
	for ch in get_children():
		remove_child(ch)
		ch.free()

	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd clear_stations:451")
	_session = null
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd clear_stations:452")
	_sound_bank = null
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd clear_stations:453")
	_audio_bridge = null
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd clear_stations:454")
	_caption_strip = null
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd clear_stations:455")
	_orchestrator = null


## Alias matching ValleyPillarHub convention.
func teardown() -> void:
	var zzt := Time.get_ticks_usec()
	clear_stations()


# ==============================================================================
# 3D Grounded Activity Station Construction (Zero Overlap on Village Green)
# ==============================================================================

func build_stations(world: ValleyWorld, build_visuals: bool = true) -> Array[Dictionary]:
	var zzt := Time.get_ticks_usec()
	_clear_visual_nodes()
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd build_stations:469")
	_ensure_simulators()
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd build_stations:470")
	if world == null:
		return []

	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd build_stations:473")
	for spec: Dictionary in ScreenWords.said(STATION_SPECS):
		var vox: Vector3i = spec["voxel"] as Vector3i
		var g_info := ValleyGround.grounded_voxel(world, vox)
		var grounded_vox: Vector3i = g_info["voxel"] as Vector3i
		var wpos: Vector3 = g_info["world_pos"] as Vector3
		var rec: Dictionary = {
			"id": String(spec["id"]),
			"title": String(spec["title"]),
			"short_label": String(spec["short_label"]),
			"sim_label": String(spec["sim_label"]),
			"voxel": grounded_vox,
			"world_pos": wpos,
			"accent_hex": String(spec["accent_hex"]),
			"roof_hex": String(spec["roof_hex"]),
			"motto": String(spec["motto"]),
			"actions": (spec["actions"] as Array).duplicate(true),
			"grounded": wpos.is_finite(),
		}
		_stations.append(rec)
		_by_id[String(rec["id"])] = rec

		if build_visuals:
			var st_root := _build_station_mesh(rec)
			add_child(st_root)
			_visual_nodes.append(st_root)

	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd build_stations:499")
	return list_stations()


static func _make_mat(col: Color, rough: float = 0.88, metal: float = 0.0, emit_energy: float = 0.0) -> StandardMaterial3D:
	var zzt := Time.get_ticks_usec()
	var m := StandardMaterial3D.new()
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd _make_mat:504")
	m.albedo_color = col
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd _make_mat:505")
	m.roughness = rough
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd _make_mat:506")
	m.metallic = metal
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd _make_mat:507")
	if emit_energy > 0.0:
		m.emission_enabled = true
		m.emission = col
		m.emission_energy_multiplier = emit_energy
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd _make_mat:511")
	return m


static func _add_box(parent: Node3D, sz: Vector3, pos: Vector3, mat: Material, rot_deg: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var zzt := Time.get_ticks_usec()
	var mi := MeshInstance3D.new()
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd _add_box:516")
	var bx := BoxMesh.new()
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd _add_box:517")
	bx.size = sz
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd _add_box:518")
	mi.mesh = bx
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd _add_box:519")
	mi.material_override = mat
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd _add_box:520")
	mi.position = pos
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd _add_box:521")
	if rot_deg != Vector3.ZERO:
		mi.rotation_degrees = rot_deg
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd _add_box:523")
	parent.add_child(mi)
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd _add_box:524")
	return mi


func _build_station_mesh(rec: Dictionary) -> Node3D:
	var zzt := Time.get_ticks_usec()
	var st_id := String(rec["id"])
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd _build_station_mesh:529")
	var root_n := Node3D.new()
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd _build_station_mesh:530")
	root_n.name = "ActivityStation_%s" % st_id
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd _build_station_mesh:531")
	root_n.position = rec["world_pos"] as Vector3

	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd _build_station_mesh:533")
	var accent := Color.html(String(rec["accent_hex"]))
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd _build_station_mesh:534")
	var roof_c := Color.html(String(rec["roof_hex"]))

	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd _build_station_mesh:536")
	var mat_stone := _make_mat(Color(0.54, 0.51, 0.46), 0.93)
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd _build_station_mesh:537")
	var mat_dark_stone := _make_mat(Color(0.36, 0.34, 0.31), 0.94)
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd _build_station_mesh:538")
	var mat_oak := _make_mat(Color(0.40, 0.27, 0.16), 0.88)
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd _build_station_mesh:539")
	var mat_dark_oak := _make_mat(Color(0.26, 0.17, 0.10), 0.90)
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd _build_station_mesh:540")
	var mat_iron := _make_mat(Color(0.24, 0.25, 0.28), 0.48, 0.65)
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd _build_station_mesh:541")
	var mat_steel := _make_mat(Color(0.72, 0.75, 0.80), 0.28, 0.82)
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd _build_station_mesh:542")
	var mat_brass := _make_mat(Color(0.82, 0.64, 0.26), 0.32, 0.72)
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd _build_station_mesh:543")
	var mat_cloth := _make_mat(roof_c, 0.86)
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd _build_station_mesh:544")
	var mat_accent := _make_mat(accent, 0.45, 0.25)
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd _build_station_mesh:545")
	var mat_parchment := _make_mat(Color(0.90, 0.83, 0.68), 0.90)
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd _build_station_mesh:546")
	var mat_sand := _make_mat(Color(0.74, 0.66, 0.49), 0.95)
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd _build_station_mesh:547")
	var mat_ember := _make_mat(Color(1.0, 0.46, 0.14), 0.40, 0.0, 2.3)
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd _build_station_mesh:548")
	var mat_lantern := _make_mat(accent.lightened(0.30), 0.30, 0.0, 1.8)

	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd _build_station_mesh:550")
	match st_id:
		"sparring_ring":
			# Octagonal sand sparring pad + timber kerbs
			_add_box(root_n, Vector3(2.50, 0.08, 2.50), Vector3(0.0, 0.04, 0.0), mat_sand)
			for side_pos: Array in [
				[Vector3(0.0, 0.11, -1.26), Vector3(2.64, 0.16, 0.16)],
				[Vector3(0.0, 0.11, 1.26), Vector3(2.64, 0.16, 0.16)],
				[Vector3(-1.26, 0.11, 0.0), Vector3(0.16, 0.16, 2.36)],
				[Vector3(1.26, 0.11, 0.0), Vector3(0.16, 0.16, 2.36)],
			]:
				_add_box(root_n, side_pos[1] as Vector3, side_pos[0] as Vector3, mat_oak)
			# Center Tilting Pell post + crossbar arms + iron-banded target shield
			_add_box(root_n, Vector3(0.56, 0.24, 0.56), Vector3(0.0, 0.18, 0.0), mat_stone)
			_add_box(root_n, Vector3(0.28, 1.72, 0.28), Vector3(0.0, 1.06, 0.0), mat_oak)
			_add_box(root_n, Vector3(1.28, 0.18, 0.18), Vector3(0.0, 1.46, 0.0), mat_dark_oak)
			_add_box(root_n, Vector3(0.54, 0.64, 0.10), Vector3(0.0, 1.38, 0.20), mat_cloth)
			_add_box(root_n, Vector3(0.20, 0.20, 0.14), Vector3(0.0, 1.38, 0.24), mat_brass)
			_add_box(root_n, Vector3(0.32, 0.34, 0.32), Vector3(0.0, 1.98, 0.0), mat_iron)
			# Side weapon rack with practice steel sword & banner lance
			_add_box(root_n, Vector3(0.92, 0.14, 0.34), Vector3(-0.88, 0.14, -0.78), mat_dark_oak)
			_add_box(root_n, Vector3(0.10, 1.08, 0.10), Vector3(-1.24, 0.62, -0.78), mat_oak)
			_add_box(root_n, Vector3(0.10, 1.08, 0.10), Vector3(-0.52, 0.62, -0.78), mat_oak)
			_add_box(root_n, Vector3(0.92, 0.10, 0.10), Vector3(-0.88, 1.04, -0.78), mat_oak)
			var rack := MeshInstance3D.new()
			rack.name = "RackGear"
			rack.mesh = VoxelGear.display_mesh([
				["arming_sword", "iron", Transform3D(Basis(Vector3.BACK, deg_to_rad(5.0)) * Basis(Vector3.UP, -PI / 2.0), Vector3(-1.02, 0.39, -0.70))],
				["ash_spear", "iron", Transform3D(Basis(Vector3.BACK, deg_to_rad(-4.0)) * Basis(Vector3.UP, -PI / 2.0), Vector3(-0.74, 0.44, -0.70))],
			])
			root_n.add_child(rack)
			# Corner captain pennant & lantern finial
			_add_box(root_n, Vector3(0.12, 2.38, 0.12), Vector3(1.12, 1.19, -1.08), mat_dark_oak)
			_add_box(root_n, Vector3(0.68, 0.44, 0.05), Vector3(0.76, 2.02, -1.08), mat_cloth)
			_add_box(root_n, Vector3(0.56, 0.10, 0.07), Vector3(0.76, 2.02, -1.08), mat_accent)
			_add_box(root_n, Vector3(0.24, 0.28, 0.24), Vector3(1.12, 2.48, -1.08), mat_lantern)

		"travellers_hearth":
			# Dressed fieldstone hearth ring + glowing oak embers
			_add_box(root_n, Vector3(1.56, 0.12, 1.56), Vector3(0.0, 0.06, 0.0), mat_dark_stone)
			for ring_pt: Vector3 in [
				Vector3(-0.62, 0.22, -0.62), Vector3(0.0, 0.24, -0.72), Vector3(0.62, 0.22, -0.62),
				Vector3(-0.72, 0.24, 0.0), Vector3(0.72, 0.24, 0.0),
				Vector3(-0.62, 0.22, 0.62), Vector3(0.0, 0.24, 0.72), Vector3(0.62, 0.22, 0.62),
			]:
				_add_box(root_n, Vector3(0.42, 0.28, 0.42), ring_pt, mat_stone)
			_add_box(root_n, Vector3(0.78, 0.20, 0.78), Vector3(0.0, 0.18, 0.0), mat_ember)
			_add_box(root_n, Vector3(0.88, 0.14, 0.16), Vector3(0.0, 0.26, 0.0), mat_dark_oak, Vector3(0, 34, 8))
			_add_box(root_n, Vector3(0.88, 0.14, 0.16), Vector3(0.0, 0.28, 0.0), mat_dark_oak, Vector3(0, -38, -8))
			# Forged iron tripod & suspended bubbling cast-iron cauldron
			_add_box(root_n, Vector3(0.08, 1.92, 0.08), Vector3(-0.56, 0.96, -0.44), mat_iron, Vector3(14, 0, -16))
			_add_box(root_n, Vector3(0.08, 1.92, 0.08), Vector3(0.56, 0.96, -0.44), mat_iron, Vector3(14, 0, 16))
			_add_box(root_n, Vector3(0.08, 1.92, 0.08), Vector3(0.0, 0.96, 0.64), mat_iron, Vector3(-18, 0, 0))
			_add_box(root_n, Vector3(0.06, 0.54, 0.06), Vector3(0.0, 1.48, 0.0), mat_iron)
			_add_box(root_n, Vector3(0.68, 0.48, 0.68), Vector3(0.0, 0.94, 0.0), mat_iron)
			_add_box(root_n, Vector3(0.56, 0.08, 0.56), Vector3(0.0, 1.18, 0.0), mat_accent)
			# Side whetstone bench & stacked split oak firewood
			_add_box(root_n, Vector3(0.74, 0.56, 0.46), Vector3(1.16, 0.28, -0.22), mat_oak)
			_add_box(root_n, Vector3(0.46, 0.16, 0.24), Vector3(1.16, 0.64, -0.22), mat_stone)
			_add_box(root_n, Vector3(0.56, 0.34, 0.44), Vector3(-1.12, 0.17, 0.36), mat_oak)
			_add_box(root_n, Vector3(0.24, 0.28, 0.24), Vector3(0.0, 2.02, 0.0), mat_lantern)

		"guild_strongbox":
			# Stone plinth + Guild artificer timber workbench
			_add_box(root_n, Vector3(2.16, 0.18, 1.24), Vector3(0.0, 0.09, 0.0), mat_stone)
			_add_box(root_n, Vector3(0.20, 0.82, 0.20), Vector3(-0.84, 0.58, -0.42), mat_dark_oak)
			_add_box(root_n, Vector3(0.20, 0.82, 0.20), Vector3(0.84, 0.58, -0.42), mat_dark_oak)
			_add_box(root_n, Vector3(0.20, 0.82, 0.20), Vector3(-0.84, 0.58, 0.42), mat_dark_oak)
			_add_box(root_n, Vector3(0.20, 0.82, 0.20), Vector3(0.84, 0.58, 0.42), mat_dark_oak)
			_add_box(root_n, Vector3(2.04, 0.14, 1.10), Vector3(0.0, 1.02, 0.0), mat_oak)
			# Iron-banded Guild 5-Pin Practice Strongbox with brass wardlock faceplate
			_add_box(root_n, Vector3(0.92, 0.60, 0.64), Vector3(-0.34, 1.38, 0.0), mat_dark_oak)
			_add_box(root_n, Vector3(0.98, 0.10, 0.68), Vector3(-0.34, 1.20, 0.0), mat_iron)
			_add_box(root_n, Vector3(0.98, 0.10, 0.68), Vector3(-0.34, 1.58, 0.0), mat_iron)
			_add_box(root_n, Vector3(0.26, 0.30, 0.08), Vector3(-0.34, 1.38, 0.34), mat_brass)
			# Rigged crossbow tripwire practice frame beside chest
			_add_box(root_n, Vector3(0.12, 1.10, 0.12), Vector3(0.46, 1.60, -0.34), mat_oak)
			_add_box(root_n, Vector3(0.12, 1.10, 0.12), Vector3(0.92, 1.60, 0.34), mat_oak)
			_add_box(root_n, Vector3(0.68, 0.12, 0.16), Vector3(0.66, 1.56, 0.0), mat_iron, Vector3(0, 26, 0))
			_add_box(root_n, Vector3(0.16, 0.16, 0.68), Vector3(0.66, 1.56, 0.0), mat_dark_oak)
			_add_box(root_n, Vector3(0.24, 0.24, 0.06), Vector3(0.46, 2.04, -0.34), mat_accent)
			_add_box(root_n, Vector3(0.22, 0.28, 0.22), Vector3(0.46, 2.28, -0.34), mat_lantern)

		"royal_stables":
			# Cobble farrier pad + hitching rail & Royal Post lantern
			_add_box(root_n, Vector3(2.40, 0.14, 1.60), Vector3(0.0, 0.07, 0.0), mat_stone)
			_add_box(root_n, Vector3(0.18, 1.44, 0.18), Vector3(-0.96, 0.82, -0.52), mat_oak)
			_add_box(root_n, Vector3(0.18, 2.16, 0.18), Vector3(0.96, 1.18, -0.52), mat_oak)
			_add_box(root_n, Vector3(2.14, 0.14, 0.14), Vector3(0.0, 1.24, -0.52), mat_dark_oak)
			_add_box(root_n, Vector3(0.54, 0.34, 0.08), Vector3(0.96, 1.84, -0.44), mat_accent)
			# Oak anvil stump + horned iron farrier anvil + quench tub + oats trough
			_add_box(root_n, Vector3(0.62, 0.68, 0.62), Vector3(-0.18, 0.46, 0.18), mat_dark_oak)
			_add_box(root_n, Vector3(0.76, 0.26, 0.36), Vector3(-0.18, 0.92, 0.18), mat_iron)
			_add_box(root_n, Vector3(0.32, 0.16, 0.22), Vector3(0.30, 0.96, 0.18), mat_steel)
			_add_box(root_n, Vector3(0.56, 0.44, 0.56), Vector3(0.78, 0.34, 0.30), mat_dark_oak)
			_add_box(root_n, Vector3(0.44, 0.08, 0.44), Vector3(0.78, 0.54, 0.30), mat_steel)
			_add_box(root_n, Vector3(0.84, 0.46, 0.42), Vector3(-0.78, 0.35, 0.44), mat_oak)
			_add_box(root_n, Vector3(0.70, 0.08, 0.30), Vector3(-0.78, 0.56, 0.44), mat_sand)
			_add_box(root_n, Vector3(0.24, 0.30, 0.24), Vector3(0.96, 2.38, -0.52), mat_lantern)

		"war_council_table":
			# Carved campaign dais + broad oak war map-table with splayed parchment map
			_add_box(root_n, Vector3(2.24, 0.16, 1.64), Vector3(0.0, 0.08, 0.0), mat_stone)
			_add_box(root_n, Vector3(0.22, 0.84, 0.22), Vector3(-0.78, 0.56, -0.46), mat_dark_oak)
			_add_box(root_n, Vector3(0.22, 0.84, 0.22), Vector3(0.78, 0.56, -0.46), mat_dark_oak)
			_add_box(root_n, Vector3(0.22, 0.84, 0.22), Vector3(-0.78, 0.56, 0.46), mat_dark_oak)
			_add_box(root_n, Vector3(0.22, 0.84, 0.22), Vector3(0.78, 0.56, 0.46), mat_dark_oak)
			_add_box(root_n, Vector3(1.92, 0.14, 1.24), Vector3(0.0, 1.02, 0.0), mat_oak)
			_add_box(root_n, Vector3(1.48, 0.04, 0.92), Vector3(0.0, 1.11, 0.0), mat_parchment)
			# Tactical formation tokens & brass rally horn on table
			_add_box(root_n, Vector3(0.18, 0.16, 0.12), Vector3(-0.36, 1.20, -0.10), mat_accent)
			_add_box(root_n, Vector3(0.18, 0.16, 0.12), Vector3(-0.14, 1.20, -0.10), mat_accent)
			_add_box(root_n, Vector3(0.18, 0.16, 0.12), Vector3(0.10, 1.20, 0.12), mat_iron)
			_add_box(root_n, Vector3(0.36, 0.12, 0.14), Vector3(0.46, 1.18, 0.16), mat_brass, Vector3(0, 24, 0))
			# Tall Sworn Retinue crimson-gold standard banner behind table
			_add_box(root_n, Vector3(0.12, 2.54, 0.12), Vector3(0.0, 1.35, -0.72), mat_iron)
			_add_box(root_n, Vector3(0.96, 0.10, 0.10), Vector3(0.0, 2.38, -0.72), mat_brass)
			_add_box(root_n, Vector3(0.84, 1.12, 0.06), Vector3(0.0, 1.80, -0.72), mat_cloth)
			_add_box(root_n, Vector3(0.28, 0.42, 0.08), Vector3(0.0, 1.88, -0.72), mat_brass)
			_add_box(root_n, Vector3(0.24, 0.28, 0.24), Vector3(0.0, 2.68, -0.72), mat_lantern)

		_: # hunters_trailhead
			# Moss-loam spoor inspection slab + ranger trailhead signpost + wind-vane
			_add_box(root_n, Vector3(1.88, 0.16, 1.48), Vector3(0.0, 0.08, 0.0), mat_dark_stone)
			_add_box(root_n, Vector3(1.56, 0.08, 1.16), Vector3(0.0, 0.18, 0.06), mat_sand)
			# Raised carved hoofprint & claw-track spoor stones
			_add_box(root_n, Vector3(0.28, 0.08, 0.28), Vector3(-0.34, 0.24, 0.12), mat_accent)
			_add_box(root_n, Vector3(0.28, 0.08, 0.28), Vector3(0.28, 0.24, -0.06), mat_brass)
			# Carved trailhead oak post with directional trail boards & antler crest
			_add_box(root_n, Vector3(0.22, 2.28, 0.22), Vector3(0.0, 1.24, -0.48), mat_oak)
			_add_box(root_n, Vector3(1.16, 0.20, 0.10), Vector3(0.24, 1.72, -0.44), mat_dark_oak)
			_add_box(root_n, Vector3(0.98, 0.18, 0.10), Vector3(-0.22, 1.42, -0.44), mat_oak)
			# Antler trophy silhouette + brass wind-scent vane
			_add_box(root_n, Vector3(0.42, 0.10, 0.08), Vector3(-0.26, 2.02, -0.48), mat_parchment, Vector3(0, 0, -28))
			_add_box(root_n, Vector3(0.42, 0.10, 0.08), Vector3(0.26, 2.02, -0.48), mat_parchment, Vector3(0, 0, 28))
			_add_box(root_n, Vector3(0.74, 0.08, 0.08), Vector3(0.0, 2.46, -0.48), mat_brass, Vector3(0, 45, 0))
			_add_box(root_n, Vector3(0.24, 0.28, 0.24), Vector3(0.0, 2.66, -0.48), mat_lantern)

	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd _build_station_mesh:687")
	if DisplayServer.get_name() != "headless":
		var glow := OmniLight3D.new()
		glow.light_color = accent.lightened(0.35)
		glow.light_energy = 1.45 if st_id == "travellers_hearth" else 1.10
		glow.omni_range = 4.6
		glow.shadow_enabled = false
		glow.position = Vector3(0.0, 2.35, 0.0)
		root_n.add_child(glow)

		var lbl := Label3D.new()
		lbl.name = "ProximityBillboard"
		InputPrompt.live(lbl, ScreenWords.raw("valley.activity_stations.approach", {"short_label": String(rec["short_label"])}))
		lbl.font_size = 28
		lbl.pixel_size = 0.0042
		lbl.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
		lbl.modulate = Color(0.99, 0.95, 0.84)
		lbl.outline_modulate = Color(0.07, 0.05, 0.04, 0.94)
		lbl.outline_size = 6
		lbl.position = Vector3(0.0, 2.75, 0.0)
		lbl.visible = false
		root_n.add_child(lbl)

	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd _build_station_mesh:709")
	return root_n


## Keeps all 3D station billboards hidden by default; only reveals one within <= 3.0m when faced.
func update_proximity_labels(player_pos: Vector3, player_forward: Vector3 = Vector3.ZERO, max_dist_m: float = 3.0) -> void:
	var zzt := Time.get_ticks_usec()
	var has_fwd := player_forward.length_squared() > 0.001
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd update_proximity_labels:715")
	var fwd_xz := Vector2(player_forward.x, player_forward.z).normalized() if has_fwd else Vector2.ZERO
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd update_proximity_labels:716")
	for n: Node3D in _visual_nodes:
		if not is_instance_valid(n):
			continue
		var lbl := n.get_node_or_null("ProximityBillboard") as Label3D
		if lbl == null:
			continue
		if not player_pos.is_finite():
			lbl.visible = false
			continue
		var delta := Vector2(n.position.x - player_pos.x, n.position.z - player_pos.z)
		var dist := delta.length()
		var facing := true
		if has_fwd and dist > 0.05:
			facing = fwd_xz.dot(delta / dist) >= 0.35
		lbl.visible = (dist <= max_dist_m) and facing


# ==============================================================================
# Station Queries & Proximity Resolution
# ==============================================================================

func list_stations() -> Array[Dictionary]:
	var zzt := Time.get_ticks_usec()
	var out: Array[Dictionary] = []
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd list_stations:739")
	for s: Dictionary in _stations:
		out.append(s.duplicate(true))
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd list_stations:741")
	return out


func station_count() -> int:
	var zzt := Time.get_ticks_usec()
	return _stations.size()


func get_station(station_id: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var key := station_id.strip_edges().to_lower()
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd get_station:750")
	if not _by_id.has(key):
		return {}
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd get_station:752")
	return (_by_id[key] as Dictionary).duplicate(true)


func find_nearest_station(world_pos: Vector3, max_dist_m: float = INTERACT_RADIUS_M) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if not world_pos.is_finite():
		return {}
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd find_nearest_station:758")
	var best: Dictionary = {}
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd find_nearest_station:759")
	var best_d := max_dist_m
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd find_nearest_station:760")
	for s: Dictionary in _stations:
		var wp: Vector3 = s["world_pos"] as Vector3
		var d := Vector2(world_pos.x - wp.x, world_pos.z - wp.z).length()
		if d <= best_d:
			best_d = d
			best = s.duplicate(true)
			best["distance_m"] = d
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd find_nearest_station:767")
	return best


func get_last_action_receipt() -> Dictionary:
	var zzt := Time.get_ticks_usec()
	return _last_action_receipt.duplicate(true)


# ==============================================================================
# Per-Slot Simulator Initialization & Strict Multi-Player Isolation
# ==============================================================================

static func _sparring_dummy_slot(slot_id: int) -> int:
	var zzt := Time.get_ticks_usec()
	return SPARRING_DUMMY_OFFSET + clampi(slot_id, 0, MAX_SLOT_ID)


static func _lock_id_for_slot(slot_id: int) -> String:
	var zzt := Time.get_ticks_usec()
	return "valley_wardlock_s%d" % slot_id


static func _trap_id_for_slot(slot_id: int) -> String:
	var zzt := Time.get_ticks_usec()
	return "valley_crossbow_s%d" % slot_id


func ensure_slot_initialized(slot_id: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var sid := clampi(slot_id, 0, MAX_SLOT_ID)
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd ensure_slot_initialized:792")
	_ensure_simulators()
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd ensure_slot_initialized:793")
	if _slot_states.has(sid):
		return _slot_states[sid] as Dictionary
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd ensure_slot_initialized:795")
	var was_muted := AudioServer.is_bus_mute(0)

	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd ensure_slot_initialized:797")
	var person_id := 1001 + sid
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd ensure_slot_initialized:798")
	if _session != null and _session.game_session != null and _session.game_session.slots != null:
		if _session.game_session.slots.is_active(sid):
			person_id = int(_session.game_session.slots.person_of(sid))

	# 1. CombatFeelDirector: register player slot + dedicated per-slot sparring pell dummy (zero cross-slot bleed!)
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd ensure_slot_initialized:803")
	var dummy_sid := _sparring_dummy_slot(sid)
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd ensure_slot_initialized:804")
	if not combat_sim.has_slot(sid):
		combat_sim.register_slot(sid, {
			"display_name": ScreenWords.w("valley.activity_stations.wayfarer"),
			"weapon_family": "blade",
			"armour_material": "plate",
			"shield_material": "plate",
			"pos_x_mm": 0,
			"pos_z_mm": 0,
			"colour_blind_cues": "high_contrast_symbols",
		})
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd ensure_slot_initialized:814")
	if not combat_sim.has_slot(dummy_sid):
		combat_sim.register_slot(dummy_sid, {
			"display_name": ScreenWords.w("valley.activity_stations.captains_pell_dummy"),
			"weapon_family": "blade",
			"armour_material": "plate",
			"shield_material": "wood",
			"pos_x_mm": 1600,
			"pos_z_mm": 0,
			"colour_blind_cues": "high_contrast_symbols",
		})

	# 2. CampcraftHearthSim: register slot with seasoned oak, venison pantry & whetstone kit
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd ensure_slot_initialized:826")
	if campcraft_sim.get_slot_state(sid).is_empty():
		campcraft_sim.register_slot(sid, {
			"person_id": person_id,
			"display_name": ScreenWords.w("valley.activity_stations.traveller"),
			"biome": "temperate",
			"weather": "clear",
			"tinder_moisture_milli": 120,
			"cook_skill_milli": 760,
			"blade_durability_milli": 64000,
			"blade_sharpness_milli": 900,
			"whetstone_uses": 16,
			"fuel_stock": {
				"green_wood": 4,
				"pine_deadfall": 6,
				"seasoned_oak": 16,
				"birch_charcoal": 6,
			},
			"pantry": {
				"venison": 12,
				"boar_meat": 6,
				"barley": 12,
				"herbs": 12,
				"salt": 12,
				"honey": 8,
				"wine": 4,
				"citrus": 6,
				"mushrooms": 12,
			},
		})
		campcraft_sim.pitch_shelter(sid, "stone_ring_hearth")

	# 3. LockpickTrapStealthSim: register slot + per-slot isolated 5-pin Treasury Wardlock & Tripwire Crossbow
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd ensure_slot_initialized:858")
	if stealth_sim.get_slot_state(sid).is_empty():
		stealth_sim.register_slot(sid, {
			"person_id": person_id,
			"display_name": ScreenWords.w("valley.activity_stations.apprentice"),
			"pick_tier": "spring_steel",
			"spring_steel_count": 10,
			"iron_pick_count": 8,
			"lockpick_skill_milli": 720,
			"trap_disarm_skill_milli": 780,
			"perception_milli": 840,
			"pos_x_mm": 0,
			"pos_z_mm": 0,
		})
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd ensure_slot_initialized:871")
	var lid := _lock_id_for_slot(sid)
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd ensure_slot_initialized:872")
	if stealth_sim.get_lock_state(lid).is_empty():
		stealth_sim.add_lock(lid, "treasury_wardlock", 1200, 0, ScreenWords.w("valley.activity_stations.guild_master"))
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd ensure_slot_initialized:874")
	var tid := _trap_id_for_slot(sid)
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd ensure_slot_initialized:875")
	if stealth_sim.get_trap_state(tid).is_empty():
		stealth_sim.add_trap(tid, "tripwire_crossbow", 1400, 0)

	# 4. HorsemanshipStablesSim: register slot + acquire Destrier Warhorse
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd ensure_slot_initialized:879")
	var mount_id := 0
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd ensure_slot_initialized:880")
	if not horsemanship_sim.has_slot(sid):
		horsemanship_sim.register_slot(sid, person_id, {
			"rider_name": ScreenWords.w("valley.activity_stations.wayfarer"),
			"silver_coins": 320,
			"riding_skill_milli": 740,
			"supplies": {"oat_bag": 8, "sweet_apples": 6, "warm_bran_mash": 4, "curry_comb_uses": 24},
		})
		var m_res := horsemanship_sim.acquire_mount(sid, "destrier_warhorse", ScreenWords.w("valley.activity_stations.ironclad_destrier"), {
			"shoe_type": "iron_shoes",
			"barding_tier": "mail_barding",
		})
		mount_id = int(m_res.get("mount_id", 0))
	else:
		mount_id = int(horsemanship_sim.get_slot_state(sid).get("active_mount_id", 0))

	# 5. CompanionRetinueSim: register slot + banner proximity
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd ensure_slot_initialized:896")
	retinue_sim.register_slot(sid, person_id)
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd ensure_slot_initialized:897")
	retinue_sim.set_war_banner_proximity(sid, true)

	# 6. WildlifeEcologySim: register hunter slot + seed fresh Red Stag & Dire Wolf spoor trails
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd ensure_slot_initialized:900")
	wildlife_sim.register_hunter_slot(sid, person_id, {"gore_level": "low", "colour_blind_cues": "shapes"})
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd ensure_slot_initialized:901")
	if wildlife_sim.get_slot_spoor_trails(sid).is_empty():
		wildlife_sim.spawn_spoor_trail(sid, "temperate_woodland", "red_deer", "hoofprint", {"heading_deg": 42, "freshness_milli": 960})
		wildlife_sim.spawn_spoor_trail(sid, "temperate_woodland", "dire_wolf_pack", "claw_bark", {"heading_deg": 215, "freshness_milli": 920})

	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd ensure_slot_initialized:905")
	var slot_rec := {
		"slot_id": sid,
		"person_id": person_id,
		"mount_id": mount_id,
		"action_counts": {
			"sparring_ring": 0,
			"travellers_hearth": 0,
			"guild_strongbox": 0,
			"royal_stables": 0,
			"war_council_table": 0,
			"hunters_trailhead": 0,
		},
		"sparring_arc_idx": 0,
		"sparring_weapon_idx": 0,
		"formation_idx": 0,
		"spoor_toggle": 0,
		"lock_cycle": 0,
		"trap_cycle": 0,
		"last_summary_by_station": {},
		"last_badge_by_station": {},
		"last_cue_by_station": {},
		"last_scent_upwind_mm": 0,
		"last_scent_downwind_mm": 0,
		"last_foodweb_survey": {},
		"last_sparring_outcome": "",
		"last_sparring_sparks": 0,
	}
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd ensure_slot_initialized:932")
	_slot_states[sid] = slot_rec
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd ensure_slot_initialized:933")
	if was_muted or DisplayServer.get_name() == "headless":
		AudioServer.set_bus_mute(0, true)
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd ensure_slot_initialized:935")
	return slot_rec


func get_slot_summary(slot_id: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var sid := clampi(slot_id, 0, MAX_SLOT_ID)
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd get_slot_summary:940")
	if not _slot_states.has(sid):
		return {}
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd get_slot_summary:942")
	return (_slot_states[sid] as Dictionary).duplicate(true)


# ==============================================================================
# Live Interactive Station Actions (Mutate Simulators + 146-SFX Audio + NoticeFeed)
# ==============================================================================

func perform_station_action(station_id: String, action_id: String, slot_id: int = -1, opts: Dictionary = {}) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var sid := default_slot if slot_id < 0 else clampi(slot_id, 0, MAX_SLOT_ID)
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd perform_station_action:951")
	var st_id := station_id.strip_edges().to_lower()
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd perform_station_action:952")
	var act_id := action_id.strip_edges().to_lower()
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd perform_station_action:953")
	if not _by_id.has(st_id):
		return {"ok": false, "error": "unknown_station:" + station_id}

	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd perform_station_action:956")
	var was_muted := AudioServer.is_bus_mute(0)
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd perform_station_action:957")
	var slot_rec := ensure_slot_initialized(sid)
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd perform_station_action:958")
	var result: Dictionary = {}
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd perform_station_action:959")
	var primary_cue := "ui_notice_chime"
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd perform_station_action:960")
	var badge_text := ""
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd perform_station_action:961")
	var detail_text := ""
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd perform_station_action:962")
	var notice_line := ""

	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd perform_station_action:964")
	if _session != null and act_id in NOT_IN_A_JOURNEY:
		return {"ok": false, "error": "not_offered", "reason_text": ScreenWords.w("valley.activity_stations.the_farrier_shoes_the_horses_of")}

	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd perform_station_action:967")
	var arm := _practice_arm(sid, slot_rec, act_id)       # before the drill takes the next weapon off the rack
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd perform_station_action:968")
	var hush := _session != null and _sound_bank != null and is_instance_valid(_sound_bank)
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd perform_station_action:969")
	if hush:
		_sound_bank.captions_hushed = true
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd perform_station_action:971")
	match st_id:
		"sparring_ring":
			result = _exec_sparring_action(sid, slot_rec, act_id, opts)
		"travellers_hearth":
			result = _exec_hearth_action(sid, slot_rec, act_id, opts)
		"guild_strongbox":
			result = _exec_strongbox_action(sid, slot_rec, act_id, opts)
		"royal_stables":
			result = _exec_stables_action(sid, slot_rec, act_id, opts)
		"war_council_table":
			result = _exec_war_council_action(sid, slot_rec, act_id, opts)
		"hunters_trailhead":
			result = _exec_trailhead_action(sid, slot_rec, act_id, opts)
		_:
			result = {"ok": false, "error": "unsupported_station:" + st_id}
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd perform_station_action:986")
	if hush:
		_sound_bank.captions_hushed = false

	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd perform_station_action:989")
	if not bool(result.get("ok", false)):
		if was_muted or DisplayServer.get_name() == "headless":
			AudioServer.set_bus_mute(0, true)
		return result

	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd perform_station_action:994")
	var learned := _practise(sid, act_id, arm)
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd perform_station_action:995")
	if learned != "":
		result["detail"] = "%s %s" % [String(result.get("detail", "")), learned]
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd perform_station_action:997")
	primary_cue = String(result.get("audio_cue", "ui_notice_chime"))
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd perform_station_action:998")
	badge_text = String(result.get("badge", st_id.to_upper()))
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd perform_station_action:999")
	detail_text = String(result.get("detail", ""))
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd perform_station_action:1000")
	notice_line = String(result.get("notice_line", "%s — %s" % [badge_text, detail_text]))

	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd perform_station_action:1002")
	var counts: Dictionary = slot_rec["action_counts"]
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd perform_station_action:1003")
	counts[st_id] = int(counts.get(st_id, 0)) + 1
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd perform_station_action:1004")
	_total_actions += 1
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd perform_station_action:1005")
	(slot_rec["last_summary_by_station"] as Dictionary)[st_id] = detail_text
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd perform_station_action:1006")
	(slot_rec["last_badge_by_station"] as Dictionary)[st_id] = badge_text
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd perform_station_action:1007")
	(slot_rec["last_cue_by_station"] as Dictionary)[st_id] = primary_cue

	# 1. Dispatch real on-disk 146-SFX MP3 audio + CaptionStrip entry via SoundBank (headless mute safe!)
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd perform_station_action:1010")
	var audio_receipt := _dispatch_station_audio(sid, primary_cue, notice_line)
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd perform_station_action:1011")
	if was_muted or DisplayServer.get_name() == "headless":
		AudioServer.set_bus_mute(0, true)

	# 2. Push structured entry to canonical NoticeFeed + poll NoticeToastBar (strictly per-slot isolated!)
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd perform_station_action:1015")
	var notice_receipt := _dispatch_station_notice(sid, st_id, notice_line)

	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd perform_station_action:1017")
	var receipt := {
		"ok": true,
		"slot_id": sid,
		"station_id": st_id,
		"action_id": act_id,
		"badge": badge_text,
		"detail": detail_text,
		"notice_line": notice_line,
		"audio_cue": primary_cue,
		"audio_receipt": audio_receipt,
		"notice_receipt": notice_receipt,
		"sim_result": result.get("sim_result", {}),
		"station_action_count": int(counts[st_id]),
		"total_actions": _total_actions,
	}
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd perform_station_action:1032")
	_last_action_receipt = receipt.duplicate(true)
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd perform_station_action:1033")
	station_action_executed.emit(sid, st_id, act_id, receipt)

	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd perform_station_action:1035")
	if _modal_open and _active_station_id == st_id and _active_slot_id == sid:
		_refresh_modal()

	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd perform_station_action:1038")
	return receipt


## The weapon family a blow at the post trains: the drill's is the next waster off the rack (the one it names); the parry's
## and the answer's is the weapon in the player's hand, or the last waster when the hand holds none that fences.
func _practice_arm(sid: int, slot_rec: Dictionary, act_id: String) -> String:
	var zzt := Time.get_ticks_usec()
	if _session == null or String((PRACTICE.get(act_id, {}) as Dictionary).get("use", "")) == "" or _session.progression == null:
		return ""
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd _practice_arm:1046")
	var ws := _session.progression.weapon_skills
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd _practice_arm:1047")
	var rack := int(slot_rec["sparring_weapon_idx"])
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd _practice_arm:1048")
	if act_id == "directional_drill":
		return ws.resolve_skill_family(SPARRING_WEAPONS[(rack + 1) % SPARRING_WEAPONS.size()])
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd _practice_arm:1050")
	var lv := get_parent()
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd _practice_arm:1051")
	if lv is LivingValley and (lv as LivingValley).local_slot == sid:
		var held := ws.resolve_skill_family(ValleySkillsLife.weapon_key(lv))
		if held != "" and held != "ranged":
			return held
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd _practice_arm:1055")
	return ws.resolve_skill_family(SPARRING_WEAPONS[rack % SPARRING_WEAPONS.size()])


## Practice done: its minutes are owed to the clock and what it teaches goes to the skill's owner. Returns the line that
## says what was learned ("" when nothing was, or outside a journey).
func _practise(sid: int, act_id: String, arm: String) -> String:
	var zzt := Time.get_ticks_usec()
	var pr: Dictionary = PRACTICE.get(act_id, {})
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd _practise:1062")
	var bl := ValleySkillLessons.of(_session) if _session != null and not pr.is_empty() else null
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd _practise:1063")
	if bl == null:
		return ""
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd _practise:1065")
	var skill := ""
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd _practise:1066")
	if pr.has("use"):
		bl.owe_minutes(sid, int(pr["minutes"]))
		var got := _session.progression.weapon_skills.record_combat_use(sid, arm, String(pr["use"]), {"target_kind": "training_dummy"})
		skill = arm if int(got.get("xp_gained", 0)) > 0 else ""
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd _practise:1070")
	var book := LoreSk.book(_session)
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd _practise:1071")
	if pr.has("source") and bl.practise(sid, String(pr["bound"]), int(pr["minutes"])) and book != null:
		var did := book.use(sid, String(pr["source"]))
		skill = String(did.get("skill", "")) if float(did.get("gained", 0.0)) > 0.0 else ""
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd _practise:1074")
	var word := book.word("skills", skill, "work") if book != null and skill != "" else ""
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd _practise:1075")
	return ScreenWords.w("screen.practice.learned", {"skill": word}) if word != "" else ""


## A practice button's hint: how long it takes, and that it teaches nothing (more today) where that is so.
func _practice_hint(sid: int, act_id: String, hint: String) -> String:
	var zzt := Time.get_ticks_usec()
	var pr: Dictionary = PRACTICE.get(act_id, {})
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd _practice_hint:1081")
	if _session == null or pr.is_empty():
		return hint
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd _practice_hint:1083")
	var out := "%s. %s" % [hint, ScreenWords.w("screen.practice.takes", {"n": int(pr["minutes"])})]
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd _practice_hint:1084")
	if pr.has("use") and not _session.progression.weapon_skills.post_teaches(sid, _practice_arm(sid, ensure_slot_initialized(sid), act_id), String(pr["use"])):
		out += " " + ScreenWords.w("screen.practice.post_spent")
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd _practice_hint:1086")
	if pr.has("bound") and not bool(ValleySkillLessons.of(_session).bound_check(sid, String(pr["bound"]))["ok"]):
		out += " " + ScreenWords.w("screen.practice.day_spent")
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd _practice_hint:1088")
	return out


func _calm_combat_pair(sid: int, dummy_sid: int) -> void:
	var zzt := Time.get_ticks_usec()
	for _step in 45:
		var ps := combat_sim.get_slot_state(sid)
		var ds := combat_sim.get_slot_state(dummy_sid)
		var p_busy: bool = int(ps.get("hitstop_ticks", 0)) > 0 or int(ps.get("stagger_ticks", 0)) > 0 \
			or int(ps.get("guard_break_ticks", 0)) > 0 or bool((ps.get("telegraph", {}) as Dictionary).get("active", false)) \
			or int(ps.get("stamina_milli", 0)) < 35000
		var d_busy: bool = int(ds.get("hitstop_ticks", 0)) > 0 or int(ds.get("stagger_ticks", 0)) > 0 \
			or int(ds.get("guard_break_ticks", 0)) > 0 or bool((ds.get("telegraph", {}) as Dictionary).get("active", false)) \
			or int(ds.get("stamina_milli", 0)) < 35000
		if not p_busy and not d_busy:
			break
		combat_sim.step_slot(sid, 4)
		combat_sim.step_slot(dummy_sid, 4)


func _exec_sparring_action(sid: int, slot_rec: Dictionary, act_id: String, _opts: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if ValleyRankVerbs.is_rank_choice(act_id):   # P5: the yard's rank verbs (requisition gear)
		return _exec_rank_verb(sid, slot_rec, "sparring_ring", act_id)
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd _exec_sparring_action:1110")
	var dummy_sid := _sparring_dummy_slot(sid)
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd _exec_sparring_action:1111")
	match act_id:
		"perfect_parry":
			_calm_combat_pair(sid, dummy_sid)
			var arc_idx := int(slot_rec["sparring_arc_idx"]) % SPARRING_ARCS.size()
			var arc := SPARRING_ARCS[arc_idx]
			slot_rec["sparring_arc_idx"] = arc_idx + 1
			combat_sim.begin_telegraph(dummy_sid, arc)
			combat_sim.raise_guard(sid, arc, true)
			var clash := combat_sim.resolve_clash(dummy_sid, sid, {"auto_advance_to_active": true})
			var outcome := String(clash.get("outcome", "PERFECT_PARRY"))
			var vfx: Dictionary = clash.get("vfx", {}) as Dictionary
			var sparks := int(vfx.get("spark_count", 14))
			slot_rec["last_sparring_outcome"] = outcome
			slot_rec["last_sparring_sparks"] = sparks
			var detail := ScreenWords.w("valley.activity_stations.you_met_the_blow_and_turned_it", {"arc_words": _arc_words(arc)})
			return {
				"ok": bool(clash.get("ok", false)) and outcome == "PERFECT_PARRY",
				"audio_cue": "combat_parry",
				"badge": ScreenWords.w("valley.activity_stations.clean_parry"),
				"detail": detail,
				"notice_line": ScreenWords.w("valley.activity_stations.at_the_pell_you_turned_a_blow", {"arc_words": _arc_words(arc)}),
				"sim_result": clash,
			}

		"riposte_strike":
			# Keep dummy staggered/exposed if player just parried; clear player hit-stop cleanly first.
			for _i in 16:
				var ps := combat_sim.get_slot_state(sid)
				if int(ps.get("hitstop_ticks", 0)) <= 0 and not bool((ps.get("telegraph", {}) as Dictionary).get("active", false)):
					break
				combat_sim.step_slot(sid, 2)
			combat_sim.lower_guard(dummy_sid)
			var t_res := combat_sim.begin_telegraph(sid, "THRUST", {"is_crit": true})  # l10n: ok (the arc of a blow, an id)
			if not bool(t_res.get("ok", false)):
				_calm_combat_pair(sid, dummy_sid)
				combat_sim.begin_telegraph(sid, "THRUST", {"is_crit": true})  # l10n: ok (the arc of a blow, an id)
			var clash := combat_sim.resolve_clash(sid, dummy_sid, {"auto_advance_to_active": true})
			var outcome := String(clash.get("outcome", "RIPOSTE_STRIKE"))
			var sparks := int((clash.get("vfx", {}) as Dictionary).get("spark_count", 10))
			slot_rec["last_sparring_outcome"] = outcome
			slot_rec["last_sparring_sparks"] = sparks
			var detail := ScreenWords.w("valley.activity_stations.your_thrust_went_into_the")
			return {
				"ok": bool(clash.get("ok", false)),
				"audio_cue": "clang_metal",
				"badge": ScreenWords.w("valley.activity_stations.an_answer"),
				"detail": detail,
				"notice_line": ScreenWords.w("valley.activity_stations.at_the_pell_your_answer_landed", {"said": _said(outcome)}),
				"sim_result": clash,
			}

		"directional_drill":
			_calm_combat_pair(sid, dummy_sid)
			var w_idx := (int(slot_rec["sparring_weapon_idx"]) + 1) % SPARRING_WEAPONS.size()
			slot_rec["sparring_weapon_idx"] = w_idx
			var wfam := SPARRING_WEAPONS[w_idx]
			var arc_idx := int(slot_rec["sparring_arc_idx"]) % SPARRING_ARCS.size()
			var arc := SPARRING_ARCS[arc_idx]
			slot_rec["sparring_arc_idx"] = arc_idx + 1
			combat_sim.set_slot_equipment(sid, wfam, "plate", "humanoid", "plate")
			combat_sim.begin_telegraph(sid, arc)
			var hud_desc := combat_sim.get_telegraph_hud_descriptor(sid, sid)
			var clash := combat_sim.resolve_clash(sid, dummy_sid, {"auto_advance_to_active": true})
			var outcome := String(clash.get("outcome", "DIRECT_HIT"))
			var sparks := int((clash.get("vfx", {}) as Dictionary).get("spark_count", 8))
			slot_rec["last_sparring_outcome"] = outcome
			slot_rec["last_sparring_sparks"] = sparks
			var detail := ScreenWords.w("valley.activity_stations.you_worked_the_post_with_the", {"said": _said(wfam), "arc_words": _arc_words(arc), "said2": _said(outcome)})
			return {
				"ok": bool(clash.get("ok", false)),
				"audio_cue": "clang_metal",
				"badge": ScreenWords.w("valley.activity_stations.drill", {"wfam": wfam.capitalize()}),
				"detail": detail,
				"notice_line": ScreenWords.w("valley.activity_stations.you_drilled_with_the_at_the", {"said": _said(wfam), "arc_words": _arc_words(arc), "said2": _said(outcome)}),
				"sim_result": {"clash": clash, "hud_descriptor": hud_desc, "weapon_family": wfam},
			}
		_:
			return {"ok": false, "error": "unknown_sparring_action:" + act_id}


## P5: a rank verb chosen on the card (ValleyRankVerbs, data/progression/rank_privileges.json). A refusal shows its
## reason (the rank it needs) on the card.
func _exec_rank_verb(sid: int, slot_rec: Dictionary, st_id: String, act_id: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var rv := ValleyRankVerbs.of(_session) if _session != null else null
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd _exec_rank_verb:1195")
	if rv == null:
		return {"ok": false, "error": "no_session"}
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd _exec_rank_verb:1197")
	var res := rv.perform(act_id, sid)
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd _exec_rank_verb:1198")
	if not bool(res.get("ok", false)):
		(slot_rec["last_badge_by_station"] as Dictionary)[st_id] = ScreenWords.w("valley.activity_stations.not_now")
		(slot_rec["last_summary_by_station"] as Dictionary)[st_id] = String(res.get("reason_text", res.get("error", "")))
		if _modal_open and _active_station_id == st_id and _active_slot_id == sid:
			_refresh_modal()
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd _exec_rank_verb:1203")
	return res


func _exec_hearth_action(sid: int, _slot_rec: Dictionary, act_id: String, _opts: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var st := campcraft_sim.get_slot_state(sid)
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd _exec_hearth_action:1208")
	match act_id:
		"stoke_oak":
			var res: Dictionary
			var cue := "matter_ignite"
			if not bool(st.get("fire_lit", false)):
				res = campcraft_sim.ignite_fire(sid, "seasoned_oak", "flint_and_steel", 2)
				cue = "matter_ignite"
			else:
				res = campcraft_sim.stoke_fire(sid, "seasoned_oak", 1)
				cue = "fire_hearth"
			if not bool(res.get("ok", false)):
				return res
			var th: Dictionary = res.get("thermal", campcraft_sim.compute_thermal_balance(sid)) as Dictionary
			var temp_c := float(int(th.get("net_camp_temp_milli_c", 0))) / 1000.0
			var hrs := float(int(res.get("fire_hours_left_milli", 0))) / 1000.0
			var detail := ScreenWords.w("valley.activity_stations.seasoned_oak_burns_low_and", {"warmth_word": _warmth_word(temp_c), "exposure_status": _exposure_word(String(th.get("exposure_status", "cozy"))), "count": VoiceWords.count(roundi(hrs), "hour")})
			return {
				"ok": true,
				"audio_cue": cue,
				"badge": ScreenWords.w("valley.activity_stations.fire_stoked"),
				"detail": detail,
				"notice_line": ScreenWords.w("valley.activity_stations.you_stoked_the_travellers_fire", {"warmth_word": _warmth_word(temp_c), "count": VoiceWords.count(roundi(hrs), "hour")}),
				"sim_result": res,
			}

		"brew_pottage":
			if not bool(st.get("fire_lit", false)):
				campcraft_sim.ignite_fire(sid, "seasoned_oak", "flint_and_steel", 2)
			var cook_res := campcraft_sim.cook_recipe(sid, "venison_pottage")
			if not bool(cook_res.get("ok", false)):
				return cook_res
			var meal: Dictionary = cook_res.get("meal", {}) as Dictionary
			var meal_id := int(meal.get("meal_id", 0))
			var eat_res := campcraft_sim.eat_meal(sid, meal_id)
			if not bool(eat_res.get("ok", false)):
				return eat_res
			var buffs: Dictionary = eat_res.get("buffs", {}) as Dictionary
			var w_c := float(int(buffs.get("warmth_milli_c", 0))) / 1000.0
			var qual := String(meal.get("quality", "hearty")).to_lower()
			var detail := ScreenWords.w("valley.activity_stations.a_venison_pottage_it_warms_you", {"qual": qual, "w_c": " through" if w_c >= 2.0 else ""})
			return {
				"ok": true,
				"audio_cue": "fire_hearth",
				"badge": ScreenWords.w("valley.activity_stations.pottage", {"qual": qual.capitalize()}),
				"detail": detail,
				"notice_line": ScreenWords.w("valley.activity_stations.you_cooked_a_venison_pottage_at", {"qual": qual}),
				"sim_result": {"cook": cook_res, "eat": eat_res},
			}

		"hone_whetstone":
			var h_res := campcraft_sim.hone_blade(sid)
			if not bool(h_res.get("ok", false)):
				return h_res
			var dur_pct := int(h_res.get("durability_after_milli", 0)) / 1000
			var sharp_m := int(h_res.get("sharpness_after_milli", 1000))
			var detail := ScreenWords.w("valley.activity_stations.you_honed_your_blade_on_the", {"soundness_word": _soundness_word(dur_pct), "sharp_m": "a keen" if sharp_m >= 1000 else "a fair"})
			return {
				"ok": true,
				"audio_cue": "fire_hearth",
				"badge": ScreenWords.w("valley.activity_stations.blade_honed"),
				"detail": detail,
				"notice_line": ScreenWords.w("valley.activity_stations.you_honed_your_blade_at_the", {"soundness_word": _soundness_word(dur_pct)}),
				"sim_result": h_res,
			}
		_:
			return {"ok": false, "error": "unknown_hearth_action:" + act_id}


func _exec_strongbox_action(sid: int, slot_rec: Dictionary, act_id: String, _opts: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var lid := _lock_id_for_slot(sid)
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd _exec_strongbox_action:1278")
	var tid := _trap_id_for_slot(sid)
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd _exec_strongbox_action:1279")
	match act_id:
		"pick_wardlock_pin":
			var lk := stealth_sim.get_lock_state(lid)
			if lk.is_empty() or bool(lk.get("unlocked", false)):
				slot_rec["lock_cycle"] = int(slot_rec["lock_cycle"]) + 1
				stealth_sim.add_lock(lid, "treasury_wardlock", 1200, 0, ScreenWords.w("valley.activity_stations.guild_practice", {"lock_cycle": int(slot_rec["lock_cycle"])}))
				lk = stealth_sim.get_lock_state(lid)
			var pins: Array = lk.get("pins", []) as Array
			var pidx := clampi(int(lk.get("active_pin_index", 0)), 0, maxi(0, pins.size() - 1))
			var pin: Dictionary = pins[pidx] as Dictionary
			var sweet_mdeg := int(pin.get("sweet_spot_mdeg", 90000))
			var ideal_torque := int((LockpickTrapStealthSim.LOCK_TIERS["treasury_wardlock"] as Dictionary)["ideal_torque_milli"])
			var res := stealth_sim.apply_lockpick_tension(sid, lid, sweet_mdeg, ideal_torque)
			if not bool(res.get("ok", false)):
				return res
			var outcome := String(res.get("outcome", "SET_PIN"))
			var pset := int(res.get("pins_set", pidx + 1))
			var pcnt := int(res.get("pin_count", pins.size()))
			var cue := "ui_coin_clink"
			var opened := outcome == "UNLOCKED"
			var detail := ScreenWords.w("valley.activity_stations.the_last_pin_lifts_and_the_lid") if opened \
				else ScreenWords.w("valley.activity_stations.the_pin_clicks_and_stays_up_of", {"pset": pset, "pcnt": pcnt})
			return {
				"ok": true,
				"audio_cue": cue,
				"badge": ScreenWords.w("valley.activity_stations.it_opens") if opened else ScreenWords.w("valley.activity_stations.a_pin_set"),
				"detail": detail,
				"notice_line": ScreenWords.w("valley.activity_stations.you_opened_the_guilds_practice") if opened else ScreenWords.w("valley.activity_stations.you_set_a_pin_of_the_practice", {"pset": pset, "pcnt": pcnt}),
				"sim_result": res,
			}

		"test_spool_tension":
			var lk := stealth_sim.get_lock_state(lid)
			if lk.is_empty() or bool(lk.get("unlocked", false)):
				slot_rec["lock_cycle"] = int(slot_rec["lock_cycle"]) + 1
				stealth_sim.add_lock(lid, "treasury_wardlock", 1200, 0, ScreenWords.w("valley.activity_stations.guild_practice", {"lock_cycle": int(slot_rec["lock_cycle"])}))
				lk = stealth_sim.get_lock_state(lid)
			var pins: Array = lk.get("pins", []) as Array
			var pidx := clampi(int(lk.get("active_pin_index", 0)), 0, maxi(0, pins.size() - 1))
			var pin: Dictionary = pins[pidx] as Dictionary
			var sweet_mdeg := int(pin.get("sweet_spot_mdeg", 90000))
			# Probe outside shear window so spool tension / bind stress is cleanly felt!
			var off_angle := clampi(sweet_mdeg + 19500, 5000, 175000)
			var res := stealth_sim.apply_lockpick_tension(sid, lid, off_angle, 710)
			if not bool(res.get("ok", false)):
				return res
			var outcome := String(res.get("outcome", "FALSE_SET"))
			var felt := {
				"FALSE_SET": [ScreenWords.w("valley.activity_stations.a_false_pin"), ScreenWords.w("valley.activity_stations.the_pin_gives_a_little_and")],
				"PICK_SNAP": [ScreenWords.w("valley.activity_stations.the_pick_breaks"), ScreenWords.w("valley.activity_stations.you_leaned_on_it_too_hard_and")],
			}.get(outcome, [ScreenWords.w("valley.activity_stations.it_binds"), ScreenWords.w("valley.activity_stations.the_pin_binds_and_will_not_lift")]) as Array
			return {
				"ok": true,
				"audio_cue": "door_locked",
				"badge": String(felt[0]),
				"detail": String(felt[1]),
				"notice_line": String(felt[1]),
				"sim_result": res,
			}

		"disarm_crossbow_trap":
			var tr := stealth_sim.get_trap_state(tid)
			if tr.is_empty() or String(tr.get("state", "")) != "armed":
				slot_rec["trap_cycle"] = int(slot_rec["trap_cycle"]) + 1
				stealth_sim.add_trap(tid, "tripwire_crossbow", 1400, 0)
				tr = stealth_sim.get_trap_state(tid)
			var det := stealth_sim.detect_trap(sid, tid)
			var req := maxi(1, int(tr.get("steps_required", 2)))
			var last_step: Dictionary = {}
			for _st in req:
				last_step = stealth_sim.attempt_trap_disarm_step(sid, tid, {"tool_bonus_milli": 200})
				if String(last_step.get("outcome", "")) == "DISARMED_SALVAGED":
					break
			return {
				"ok": bool(last_step.get("ok", false)) and String(last_step.get("outcome", "")) == "DISARMED_SALVAGED",
				"audio_cue": "ui_coin_clink",
				"badge": ScreenWords.w("valley.activity_stations.trap_disarmed"),
				"detail": ScreenWords.w("valley.activity_stations.you_found_the_wire_eased_the"),
				"notice_line": ScreenWords.w("valley.activity_stations.you_disarmed_the_guilds"),
				"sim_result": {"detect": det, "disarm": last_step},
			}
		_:
			return {"ok": false, "error": "unknown_strongbox_action:" + act_id}


func _groom_bound() -> ValleySkillLessons:
	var zzt := Time.get_ticks_usec()
	return ValleySkillLessons.of(_session) if _session != null else null


func _exec_stables_action(sid: int, slot_rec: Dictionary, act_id: String, _opts: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var mid := int(slot_rec.get("mount_id", 0))
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd _exec_stables_action:1370")
	if mid == 0:
		mid = int(horsemanship_sim.get_slot_state(sid).get("active_mount_id", 0))
		slot_rec["mount_id"] = mid
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd _exec_stables_action:1373")
	match act_id:
		"groom_destrier":
			# AUDIT_1 item 4: a grooming takes an hour and bonds once a day (ValleySkillLessons "groom", the bound the
			# ledger's groom shares); refused, nothing changes and the card says when.
			var bl := _groom_bound()
			if bl != null and not bool(bl.bound_check(sid, "groom")["ok"]):
				return {"ok": false, "error": "already groomed today", "text": bl.refusal_line(sid, "groom")}
			var res := horsemanship_sim.groom_mount(sid, mid)
			if not bool(res.get("ok", false)):
				return res
			if bl != null:
				bl.bound_take(sid, "groom", ValleySkillLessons.GROOM_MINUTES)
			var tier := _bond_word(String(res.get("bond_tier", "steadied")))
			return {
				"ok": true,
				"audio_cue": "step_dirt_1",
				"badge": ScreenWords.w("valley.activity_stations.groomed"),
				"detail": ScreenWords.w("valley.activity_stations.an_hours_work_with_brush_and", {"tier": tier}),
				"notice_line": ScreenWords.w("valley.activity_stations.you_groomed_the_warhorse_an", {"tier": tier}),
				"sim_result": res,
			}

		"fit_winter_calkins":
			var res := horsemanship_sim.farrier_hot_shoe(sid, mid, "winter_calkin_shoes")
			if not bool(res.get("ok", false)):
				return res
			return {
				"ok": true,
				"audio_cue": "clang_metal",
				"badge": ScreenWords.w("valley.activity_stations.winter_shoes_fitted"),
				"detail": ScreenWords.w("valley.activity_stations.studded_iron_hot_from_the_forge"),
				"notice_line": ScreenWords.w("valley.activity_stations.the_farrier_fitted_winter_shoes"),
				"sim_result": res,
			}

		"test_charge_gait":
			var res := horsemanship_sim.execute_couched_lance_charge(sid, mid, "dirt_track", 600)
			if not bool(res.get("ok", false)):
				return res
			var hard := int(res.get("shock_power_milli_j", 0)) >= 60000000
			return {
				"ok": true,
				"audio_cue": "step_dirt_1",
				"badge": ScreenWords.w("valley.activity_stations.at_the_ring"),
				"detail": ScreenWords.w("valley.activity_stations.lance_down_full_gallop_you", {"hard": (ScreenWords.w("valley.activity_stations.struck_it_square_and_the_post") if hard else ScreenWords.w("valley.activity_stations.caught_it_with_the_edge_of_the"))}),
				"notice_line": ScreenWords.w("valley.activity_stations.you_rode_the_warhorse_at_the"),
				"sim_result": res,
			}
		_:
			return {"ok": false, "error": "unknown_stables_action:" + act_id}


func _exec_war_council_action(sid: int, slot_rec: Dictionary, act_id: String, opts: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if act_id.begins_with(DECREE_PREFIX):
		return _exec_decree(sid, slot_rec, act_id.substr(DECREE_PREFIX.length()), opts)
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd _exec_war_council_action:1428")
	if act_id.begins_with(PLOT_PREFIX):
		return _exec_plot(sid, slot_rec, act_id.substr(PLOT_PREFIX.length()), opts)
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd _exec_war_council_action:1430")
	match act_id:
		"cycle_formation":
			var target_form := String(opts.get("formation_id", "")).strip_edges().to_lower()
			if target_form == "" or not (target_form in CompanionRetinueSim.FORMATION_ORDER):
				var next_i := (int(slot_rec["formation_idx"]) + 1) % FORMATION_CYCLE.size()
				slot_rec["formation_idx"] = next_i
				target_form = FORMATION_CYCLE[next_i]
			var res := retinue_sim.set_formation(sid, target_form)
			if not bool(res.get("ok", false)):
				return res
			var form := _said(target_form)
			var detail := ScreenWords.w("valley.activity_stations.your_band_draws_up_as_a", {"form": form, "charge_shock_milli": _formation_words(int(res.get("frontal_defence_milli", 1000)), int(res.get("charge_shock_milli", 1000)))})
			return {
				"ok": true,
				"audio_cue": "ui_notice_chime",
				"badge": form.capitalize(),
				"detail": detail,
				"notice_line": ScreenWords.w("valley.activity_stations.your_band_draws_up_as_a_2", {"form": form}),
				"sim_result": res,
			}

		"sound_rally_horn":
			var res := retinue_sim.restore_morale(sid, "rally_horn")
			if not bool(res.get("ok", false)):
				return res
			var m_state := _said(String(res.get("state_after", "steady")))
			return {
				"ok": true,
				"audio_cue": "ui_notice_chime",
				"badge": ScreenWords.w("valley.activity_stations.the_horn_sounded"),
				"detail": ScreenWords.w("valley.activity_stations.heads_come_up_at_the_horn_your", {"m_state": m_state}),
				"notice_line": ScreenWords.w("valley.activity_stations.you_sounded_the_rally_horn_your", {"m_state": m_state}),
				"sim_result": res,
			}

		"campfire_banter":
			var res := retinue_sim.trigger_campfire_banter(sid)
			if not bool(res.get("ok", false)):
				return res
			var topic := String(res.get("topic", ScreenWords.w("valley.activity_stations.campfire_council")))
			var lines: Array = res.get("lines", []) as Array
			var quote := ""
			if not lines.is_empty() and lines[0] is Dictionary:
				var l0: Dictionary = lines[0] as Dictionary
				quote = "%s: \"%s\"" % [String(l0.get("speaker", ScreenWords.w("valley.activity_stations.retinue"))), String(l0.get("text", ""))]
			return {
				"ok": true,
				"audio_cue": "ui_notice_chime",
				"badge": ScreenWords.w("valley.activity_stations.by_the_fire"),
				"detail": quote if quote != "" else ScreenWords.w("valley.activity_stations.they_talk_late"),
				"notice_line": ScreenWords.w("valley.activity_stations.you_sat_with_your_companions_a"),
				"sim_result": res,
			}
		_:
			return {"ok": false, "error": "unknown_war_council_action:" + act_id}


## P5: the session's DirectiveDesk (null without a Chronicle-backed ValleySession).
func _directive_desk() -> DirectiveDesk:
	var zzt := Time.get_ticks_usec()
	if _session == null or _session.chronicle == null or not _session.chronicle.has_method(&"submit_directive"):
		return null
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd _directive_desk:1491")
	return _session.directive_desk()


## The realm's numbers on the map-table card: treasury, tax rate, host and the decree in force.
func _realm_tiles(slot_id: int) -> Array[Dictionary]:
	var zzt := Time.get_ticks_usec()
	var desk := _directive_desk()
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd _realm_tiles:1497")
	if desk == null:
		return []
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd _realm_tiles:1499")
	var rs := desk.realm_state(slot_id)
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd _realm_tiles:1500")
	if rs.is_empty() or int(rs.get("faction", 0)) == 0:
		return []
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd _realm_tiles:1502")
	var held: Array[String] = []
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd _realm_tiles:1503")
	for d_v: Variant in desk.decrees_in_force(slot_id):
		var d: Dictionary = d_v
		held.append(ScreenWords.w("valley.activity_stations.left", {"kind_token": _said(String(d.get("kind_token", ""))), "days_left": VoiceWords.count(int(d.get("days_left", 0)), "day")}))
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd _realm_tiles:1506")
	var dec := ", ".join(held) if not held.is_empty() else "none"
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd _realm_tiles:1507")
	var war := ValleyService.war_word_of(_session)
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd _realm_tiles:1508")
	var near: Array[Dictionary] = []
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd _realm_tiles:1509")
	if war != "":
		near.append({"k": ValleyService.W("near.fact"), "v": war})
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd _realm_tiles:1511")
	return near + [
		{"k": ScreenWords.w("valley.activity_stations.the_treasury"), "v": ScreenWords.w("valley.activity_stations.taxes_at_in_the_hundred", {"treasury": VoiceWords.money(int(float(rs.get("treasury", 0.0)))), "tax_rate": "%.0f" % [float(rs.get("tax_rate", 0.0)) * 100.0]})},
		{"k": ScreenWords.w("valley.activity_stations.the_realm"), "v": ScreenWords.w("valley.activity_stations.under_arms_decrees_in_force", {"army_troops": int(rs.get("army_troops", 0)), "wars": VoiceWords.count(int(rs.get("wars", 0)), "war"), "dec": dec})},
	] as Array[Dictionary]


## §20.12: the session's PlotDesk (null without a Chronicle that takes plots).
func _plot_desk() -> PlotDesk:
	var zzt := Time.get_ticks_usec()
	if _session == null or _session.chronicle == null or not _session.chronicle.has_method(&"submit_plot"):
		return null
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd _plot_desk:1521")
	return _session.plot_desk()


func _living_valley() -> LivingValley:
	var zzt := Time.get_ticks_usec()
	var n: Node = self
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd _living_valley:1526")
	while n != null and not (n is LivingValley):
		n = n.get_parent()
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd _living_valley:1528")
	return n as LivingValley


func _exec_plot(sid: int, slot_rec: Dictionary, option_id: String, opts: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var desk := _plot_desk()
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd _exec_plot:1533")
	if desk == null:
		return {"ok": false, "error": "no_chronicle"}
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd _exec_plot:1535")
	var asks := option_id.get_slice(":", 0) in ["back", "win_persuade", "win_pay"]
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd _exec_plot:1536")
	var res := desk.refuse_abed(sid) if asks and PlotDesk.abed(int(_session.chronicle.call(&"get_tick"))) else desk.issue(sid, option_id, opts)
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd _exec_plot:1537")
	if not bool(res.get("ok", false)):
		(slot_rec["last_badge_by_station"] as Dictionary)["war_council_table"] = ScreenWords.w("valley.activity_stations.not_now")
		(slot_rec["last_summary_by_station"] as Dictionary)["war_council_table"] = String(res.get("reason_text", res.get("reason", "")))
		return {"ok": false, "error": String(res.get("reason", "refused")), "reason_text": String(res.get("reason_text", ""))}
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd _exec_plot:1541")
	if asks:                                             # QA: the whole court was asked in ten minutes. To find one and speak alone takes an hour
		var lv := _living_valley()
		if lv != null:
			ValleyLawLife.pass_minutes(lv, PlotDesk.ASK_MIN)
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd _exec_plot:1545")
	var st: Dictionary = res.get("state", {}) as Dictionary
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd _exec_plot:1546")
	if not bool(st.get("in_plot", false)):
		slot_rec["plot_mode"] = false
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd _exec_plot:1548")
	var line := String(res.get("notice_text", res.get("text", "")))
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd _exec_plot:1549")
	return {
		"ok": true,
		"audio_cue": "ui_notice_chime",
		"badge": ScreenWords.w("valley.activity_stations.plot"),
		"detail": line,
		"notice_line": line,
		"sim_result": res,
	}


func _exec_decree(sid: int, slot_rec: Dictionary, directive_id: String, opts: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var desk := _directive_desk()
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd _exec_decree:1561")
	if desk == null:
		return {"ok": false, "error": "no_chronicle"}
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd _exec_decree:1563")
	var res := desk.issue(sid, directive_id, opts)
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd _exec_decree:1564")
	if not bool(res.get("ok", false)):
		(slot_rec["last_badge_by_station"] as Dictionary)["war_council_table"] = ScreenWords.w("valley.activity_stations.not_now")
		(slot_rec["last_summary_by_station"] as Dictionary)["war_council_table"] = String(res.get("reason_text", res.get("reason", "")))
		return {"ok": false, "error": String(res.get("reason", "refused")), "reason_text": String(res.get("reason_text", ""))}
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd _exec_decree:1568")
	slot_rec["decree_mode"] = false
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd _exec_decree:1569")
	slot_rec["plot_mode"] = false
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd _exec_decree:1570")
	var realm: Dictionary = res.get("realm", {}) as Dictionary
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd _exec_decree:1571")
	var detail := ScreenWords.w("valley.activity_stations.the_treasury_holds_taxes_stand", {"text": _full_stop(String(res.get("text", ""))), "treasury": VoiceWords.money(int(float(realm.get("treasury", 0.0)))), "tax_rate": "%.0f" % [float(realm.get("tax_rate", 0.0)) * 100.0], "army_troops": int(realm.get("army_troops", 0))})
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd _exec_decree:1572")
	return {
		"ok": true,
		"audio_cue": "ui_notice_chime",
		"badge": ScreenWords.w("valley.activity_stations.decree"),
		"detail": detail,
		"notice_line": ScreenWords.w("valley.activity_stations.decree_2", {"text": String(res.get("text", ""))}),
		"sim_result": res,
	}


func _exec_trailhead_action(sid: int, slot_rec: Dictionary, act_id: String, _opts: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	match act_id:
		"inspect_spoor":
			var toggle := int(slot_rec["spoor_toggle"])
			slot_rec["spoor_toggle"] = toggle + 1
			var sp_id := "red_deer" if (toggle % 2 == 0) else "dire_wolf_pack"
			var raw_kind := "hoofprint" if (toggle % 2 == 0) else "claw_bark"
			var spawned := wildlife_sim.spawn_spoor_trail(sid, "temperate_woodland", sp_id, raw_kind, {
				"heading_deg": (45 + toggle * 37) % 360,
				"freshness_milli": 960,
			})
			var tid := int(spawned.get("trail_id", 0))
			var insp := wildlife_sim.inspect_spoor_for_slot(sid, tid)
			if not bool(insp.get("ok", false)):
				return insp
			var who := String(insp.get("species_name", sp_id)).to_lower()
			var sign_word := String(insp.get("label", raw_kind)).to_lower()
			var way := compass_word(int(insp.get("heading_deg", 45 + toggle * 37)))
			return {
				"ok": true,
				"audio_cue": "step_grass",
				"badge": who.capitalize(),
				"detail": ScreenWords.w("valley.activity_stations.they_went", {"sign_word": sign_word.left(1).to_upper() + sign_word.substr(1), "who": who, "freshness_milli": _fresh_word(int(insp.get("freshness_milli", 0))), "way": way}),
				"notice_line": ScreenWords.w("valley.activity_stations.you_read_the_tracks_at_the", {"who": who, "way": way}),
				"sim_result": insp,
			}

		"check_wind_scent":
			var w_deg := wildlife_sim.wind_dir_deg
			var up := wildlife_sim.compute_scent_detection_mm("red_deer", w_deg, sid)
			var dn := wildlife_sim.compute_scent_detection_mm("dire_wolf_pack", (w_deg + 180) % 360, sid)
			var up_mm := int(up.get("detection_distance_mm", 0))
			var dn_mm := int(dn.get("detection_distance_mm", 0))
			slot_rec["last_scent_upwind_mm"] = up_mm
			slot_rec["last_scent_downwind_mm"] = dn_mm
			var detail := ScreenWords.w("valley.activity_stations.the_wind_is_out_of_the_into_it", {"compass_word": compass_word(w_deg), "paces_words": paces_words(up_mm), "paces_words2": paces_words(dn_mm)})
			return {
				"ok": true,
				"audio_cue": "step_grass",
				"badge": ScreenWords.w("valley.activity_stations.the_wind"),
				"detail": detail,
				"notice_line": ScreenWords.w("valley.activity_stations.the_wind_is_out_of_the_go_into", {"compass_word": compass_word(w_deg)}),
				"sim_result": {"upwind": up, "downwind": dn},
			}

		"survey_food_web":
			var bstate := wildlife_sim.get_biome_state("temperate_woodland")
			var ambush := wildlife_sim.compute_ambush_profile("temperate_woodland")
			var herb := int(bstate.get("herbivore_pop", 0)) / 1000
			var pred := int(bstate.get("predator_pop", 0)) / 1000
			var raid_pct := int(bstate.get("road_raid_pressure", 0)) / 1000
			var amb_pct := int(ambush.get("ambush_odds_milli", 0)) / 10
			var survey := {
				"herbivore_heads": herb,
				"predator_heads": pred,
				"raid_pressure_pct": raid_pct,
				"ambush_odds_pct": amb_pct,
				"forage_pct": int(bstate.get("forage_stock", 0)) / 1000,
			}
			slot_rec["last_foodweb_survey"] = survey
			return {
				"ok": true,
				"audio_cue": "step_grass",
				"badge": ScreenWords.w("valley.activity_stations.the_woods_counted"),
				"detail": ScreenWords.w("valley.activity_stations.of_game_and_by_the_tallies_on", {"count": VoiceWords.count(herb, "head", "head"), "count2": VoiceWords.count(pred, "wolf", "wolves"), "raid_pct": raid_pct}),
				"notice_line": ScreenWords.w("valley.activity_stations.you_counted_the_woods_of_game", {"count": VoiceWords.count(herb, "head", "head"), "count2": VoiceWords.count(pred, "wolf", "wolves")}),
				"sim_result": {"biome_state": bstate, "ambush": ambush, "survey": survey},
			}
		_:
			return {"ok": false, "error": "unknown_trailhead_action:" + act_id}


func _dispatch_station_audio(slot_id: int, cue_id: String, caption_text: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var was_muted := AudioServer.is_bus_mute(0)
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd _dispatch_station_audio:1656")
	var receipt: Dictionary = {"ok": false, "cue": cue_id, "source": "none"}
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd _dispatch_station_audio:1657")
	if _sound_bank != null and is_instance_valid(_sound_bank):
		receipt = _sound_bank.play_ui(
			StringName(cue_id),
			world_seed + _total_actions,
			slot_id,
			SoundBank.BUS_SFX,
			0.0,
			1.0,
			caption_text
		)
	elif _audio_bridge != null and is_instance_valid(_audio_bridge):
		receipt = _audio_bridge.on_ui_event(&"notice", slot_id)
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd _dispatch_station_audio:1669")
	if was_muted or DisplayServer.get_name() == "headless":
		AudioServer.set_bus_mute(0, true)
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd _dispatch_station_audio:1671")
	return receipt


func _dispatch_station_notice(slot_id: int, station_id: String, notice_line: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if _session == null or _session.notice_feed == null:
		return {"ok": false, "reason": "no_notice_feed"}
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd _dispatch_station_notice:1677")
	var nf := _session.notice_feed
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd _dispatch_station_notice:1678")
	if not nf.has_slot(slot_id):
		nf.register_slot(slot_id)
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd _dispatch_station_notice:1680")
	var cur_tick := 1440
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd _dispatch_station_notice:1681")
	if _session.chronicle != null and _session.chronicle.has_method(&"get_tick"):
		cur_tick = int(_session.chronicle.call(&"get_tick"))
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd _dispatch_station_notice:1683")
	var res := nf.push_event(slot_id, "TechniqueLearned", {
		"tick": cur_tick,
		"settlement_id": _session.active_settlement_id,
		"player_settlement_id": _session.active_settlement_id,
		"in_settlement": true,
		"is_actor": true,
		"toast_when_override": true,
		"station_id": station_id,
		"text": notice_line,
	})
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd _dispatch_station_notice:1693")
	if slot_id == default_slot and _orchestrator != null and _orchestrator.notice_toast_bar != null:
		_orchestrator.notice_toast_bar.poll(cur_tick * 1000 + _total_actions * 5000)
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd _dispatch_station_notice:1695")
	return res


# ==============================================================================
# Interactive UiSkin Activity Modal (CanvasLayer — Strictly Upright & WCAG AA)
# ==============================================================================

func is_modal_open() -> bool:
	var zzt := Time.get_ticks_usec()
	return _modal_open and _presenter != null and is_instance_valid(_presenter) and _presenter.is_open()


func active_station_id() -> String:
	var zzt := Time.get_ticks_usec()
	return _active_station_id if is_modal_open() else ""


func active_slot_id() -> int:
	var zzt := Time.get_ticks_usec()
	return _active_slot_id


func open_station(station_id: String, slot_id: int = -1, skin_override: String = "") -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var st_id := station_id.strip_edges().to_lower()
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd open_station:1716")
	if not _by_id.has(st_id):
		return {"ok": false, "error": "unknown_station:" + station_id}
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd open_station:1718")
	var sid := default_slot if slot_id < 0 else clampi(slot_id, 0, MAX_SLOT_ID)
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd open_station:1719")
	ensure_slot_initialized(sid)
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd open_station:1720")
	_ensure_modal_built()

	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd open_station:1722")
	if skin_override.strip_edges() != "":
		_modal_skin_id = skin_override.strip_edges().to_lower()
	elif _session != null:
		var cult := _session.settlement_culture(_session.active_settlement_id)
		if cult != "":
			_modal_skin_id = cult

	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd open_station:1729")
	_active_station_id = st_id
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd open_station:1730")
	_active_slot_id = sid
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd open_station:1731")
	_modal_open = true
	# The map table opens on its own page (the band and the way to the decrees), not the page last left.
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd open_station:1733")
	ensure_slot_initialized(sid)["decree_mode"] = false
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd open_station:1734")
	ensure_slot_initialized(sid)["plot_mode"] = false
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd open_station:1735")
	_refresh_modal()
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd open_station:1736")
	if not is_modal_open():
		_modal_open = false
		_active_station_id = ""
		return {"ok": false, "error": "interaction_card_blocked"}

	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd open_station:1741")
	var open_audio := _dispatch_station_audio(sid, "ui_panel_open", "")
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd open_station:1742")
	station_opened.emit(sid, st_id)
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd open_station:1743")
	return {
		"ok": true,
		"station_id": st_id,
		"slot_id": sid,
		"title": String((_by_id[st_id] as Dictionary)["title"]),
		"audio_receipt": open_audio,
	}


func close_station(play_foley: bool = false) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var prev_id := _active_station_id
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd close_station:1754")
	var prev_slot := _active_slot_id
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd close_station:1755")
	if not _modal_open:
		return {"ok": true, "was_open": false}
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd close_station:1757")
	_modal_open = false
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd close_station:1758")
	_active_station_id = ""
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd close_station:1759")
	if _presenter != null and is_instance_valid(_presenter):
		_presenter.dismiss()
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd close_station:1761")
	if play_foley:
		_dispatch_station_audio(prev_slot, "ui_panel_close", "")
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd close_station:1763")
	station_closed.emit(prev_slot, prev_id)
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd close_station:1764")
	return {"ok": true, "was_open": true, "station_id": prev_id, "slot_id": prev_slot}


func get_modal_rect() -> Rect2:
	var zzt := Time.get_ticks_usec()
	if _presenter == null or not is_instance_valid(_presenter):
		return Rect2()
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd get_modal_rect:1770")
	return _presenter.rect()


func get_action_button(index: int) -> Button:
	var zzt := Time.get_ticks_usec()
	if _presenter == null or not is_instance_valid(_presenter) or not is_modal_open():
		return null
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd get_action_button:1776")
	return _presenter.choice_button_at(index)


func is_modal_upright() -> bool:
	var zzt := Time.get_ticks_usec()
	if _presenter == null or not is_instance_valid(_presenter):
		return true
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd is_modal_upright:1782")
	return _presenter.is_upright()


static func _subtree_upright(node: Node) -> bool:
	var zzt := Time.get_ticks_usec()
	if node is Control and not is_zero_approx((node as Control).rotation):
		return false
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd _subtree_upright:1788")
	for ch in node.get_children():
		if not _subtree_upright(ch):
			return false
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd _subtree_upright:1791")
	return true


func _unhandled_input(event: InputEvent) -> void:
	var zzt := Time.get_ticks_usec()
	if not is_modal_open():
		return
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd _unhandled_input:1797")
	var want_close := (InputMap.has_action(&"menu_back") and event.is_action_pressed(&"menu_back")) \
		or (InputMap.has_action(&"pause") and event.is_action_pressed(&"pause"))
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd _unhandled_input:1799")
	if want_close:
		close_station(true)
		var vp := get_viewport()
		if vp != null:
			vp.set_input_as_handled()


func _ensure_modal_built() -> void:
	var zzt := Time.get_ticks_usec()
	if _presenter != null and is_instance_valid(_presenter):
		_presenter.bind(_orchestrator, _active_slot_id)
		return
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd _ensure_modal_built:1810")
	_presenter = InteractionCardPresenter.new()
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd _ensure_modal_built:1811")
	_presenter.name = "ModalCardPresenter"
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd _ensure_modal_built:1812")
	add_child(_presenter)
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd _ensure_modal_built:1813")
	_presenter.bind(_orchestrator, _active_slot_id)
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd _ensure_modal_built:1814")
	_presenter.choice_selected.connect(_on_card_choice)
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd _ensure_modal_built:1815")
	_presenter.dismissed.connect(func() -> void: close_station(true))


func _on_card_choice(choice_id: String) -> void:
	var zzt := Time.get_ticks_usec()
	if not is_modal_open() or not _by_id.has(_active_station_id):
		return
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd _on_card_choice:1821")
	if choice_id == WAR_STANDS or choice_id == ENVOYS_OPEN:
		var asked := _active_slot_id
		close_station(true)
		var wc: Node = get_parent().get_node_or_null(ValleyWarCampaign.NODE_NAME)
		if wc is ValleyWarCampaign:
			if choice_id == WAR_STANDS:
				(wc as ValleyWarCampaign).show_stands(asked)
			else:
				(wc as ValleyWarCampaign).show_envoys(asked)
		return
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd _on_card_choice:1831")
	if choice_id == DECREES_OPEN or choice_id == DECREES_BACK:   # P5: the map-table's realm decrees page
		ensure_slot_initialized(_active_slot_id)["decree_mode"] = choice_id == DECREES_OPEN
		_refresh_modal()
		return
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd _on_card_choice:1835")
	if choice_id == PLOTS_OPEN or choice_id == PLOTS_BACK:       # §20.12: the map-table's plots page
		ensure_slot_initialized(_active_slot_id)["plot_mode"] = choice_id == PLOTS_OPEN
		_plot_page[_active_slot_id] = "claimant"
		_refresh_modal()
		return
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd _on_card_choice:1840")
	if choice_id.begins_with(PLOTS_PAGE):                         # play review item 25: the plots page's pages
		_plot_page[_active_slot_id] = choice_id.trim_prefix(PLOTS_PAGE)
		_refresh_modal()
		return
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd _on_card_choice:1844")
	perform_station_action(_active_station_id, choice_id, _active_slot_id)
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd _on_card_choice:1845")
	_refresh_modal()   # a refused decree has no receipt; its reason shows on the card


func _on_viewport_resized() -> void:
	var zzt := Time.get_ticks_usec()
	pass   # the card's window lays itself out for the viewport


## Kept for callers; the shared card takes its look from its realm material.
func _apply_modal_theme(_size_override: Vector2 = Vector2.ZERO) -> void:
	var zzt := Time.get_ticks_usec()
	pass


func _build_telemetry_tiles(station_id: String, slot_id: int) -> Array[Dictionary]:
	var zzt := Time.get_ticks_usec()
	var slot_rec := ensure_slot_initialized(slot_id)
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd _build_telemetry_tiles:1859")
	var act_cnt := int((slot_rec["action_counts"] as Dictionary).get(station_id, 0))
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd _build_telemetry_tiles:1860")
	match station_id:
		"sparring_ring":
			var ps := combat_sim.get_slot_state(slot_id)
			var sts: Dictionary = ps.get("stats", {}) as Dictionary
			var cur_arc := SPARRING_ARCS[int(slot_rec["sparring_arc_idx"]) % SPARRING_ARCS.size()]
			return [
				{"k": ScreenWords.w("valley.activity_stations.your_tally"), "v": "%s · %s · %s" % [VoiceWords.count(int(sts.get("perfect_parries", 0)), ScreenWords.w("valley.activity_stations.clean_parry_2"), ScreenWords.w("valley.activity_stations.clean_parries")), VoiceWords.count(int(sts.get("ripostes_landed", 0)), "answer"), VoiceWords.count(int(sts.get("hits_landed", 0)), "hit")]},
				{"k": ScreenWords.w("valley.activity_stations.next_drill"), "v": "%s, %s" % [String(ps.get("weapon_family", "blade")).capitalize(), _arc_words(cur_arc)]},
				{"k": ScreenWords.w("valley.activity_stations.your_breath"), "v": _breath_word(int(ps.get("stamina_milli", 0)) / 1000)},
				{"k": ScreenWords.w("valley.activity_stations.last_clash"), "v": ("%s · %s" % [_said(String(slot_rec.get("last_sparring_outcome", ""))), VoiceWords.count(act_cnt, "drill")]) if act_cnt > 0 else ""},
			]

		"travellers_hearth":
			var st := campcraft_sim.get_slot_state(slot_id)
			var th: Dictionary = st.get("thermal", {}) as Dictionary
			var buffs: Dictionary = st.get("buffs", {}) as Dictionary
			var gear: Dictionary = st.get("gear", {}) as Dictionary
			var stats: Dictionary = st.get("stats", {}) as Dictionary
			var fire_txt := ScreenWords.w("valley.activity_stations.burning_fuel_for", {"fire_hours_left_mill": VoiceWords.count(roundi(float(int(st.get("fire_hours_left_milli", 0))) / 1000.0), "hour")}) if bool(st.get("fire_lit", false)) else "out"
			return [
				{"k": ScreenWords.w("valley.activity_stations.the_fire"), "v": ScreenWords.w("valley.activity_stations.the_camp_is", {"fire_txt": fire_txt, "net_camp_temp_milli_": _warmth_word(float(int(th.get("net_camp_temp_milli_c", 0))) / 1000.0), "exposure_status": _exposure_word(String(th.get("exposure_status", "chilly")))})},
				{"k": ScreenWords.w("valley.activity_stations.the_pot_gives"), "v": ScreenWords.w("valley.activity_stations.warmth_wind_and_heart") if int(buffs.get("stamina_buff_milli", 0)) > 0 or int(buffs.get("warmth_milli_c", 0)) > 0 else ScreenWords.w("valley.activity_stations.nothing_yet_cook_a_pottage")},
				{"k": ScreenWords.w("valley.activity_stations.your_blade"), "v": ScreenWords.w("valley.activity_stations.with_edge", {"blade_durability_mil": _soundness_word(int(gear.get("blade_durability_milli", 0)) / 1000), "blade_sharpness_mill": "a keen" if int(gear.get("blade_sharpness_milli", 1000)) >= 1000 else "a fair"})},
				{"k": ScreenWords.w("valley.activity_stations.so_far"), "v": "%s · %s · %s" % [VoiceWords.count(int(stats.get("meals_cooked", 0)), "meal"), VoiceWords.count(int(stats.get("fires_lit", 0)), "fire"), VoiceWords.count(int(stats.get("gear_actions", 0)), ScreenWords.w("valley.activity_stations.blade_honed_2"), ScreenWords.w("valley.activity_stations.blades_honed"))]},
			]

		"guild_strongbox":
			var sd := stealth_sim.get_slot_state(slot_id)
			var sts: Dictionary = sd.get("stats", {}) as Dictionary
			var lk := stealth_sim.get_lock_state(_lock_id_for_slot(slot_id))
			var tr := stealth_sim.get_trap_state(_trap_id_for_slot(slot_id))
			return [
				{"k": ScreenWords.w("valley.activity_stations.the_lock"), "v": "open" if bool(lk.get("unlocked", false)) else ScreenWords.w("valley.activity_stations.of_set", {"active_pin_index": int(lk.get("active_pin_index", 0)), "pin_count": VoiceWords.count(int(lk.get("pin_count", 5)), "pin")})},
				{"k": ScreenWords.w("valley.activity_stations.your_pick"), "v": ScreenWords.w("valley.activity_stations.felt", {"pick_max_durability_": _soundness_word(int(sd.get("pick_durability_milli", 0)) * 100 / maxi(1, int(sd.get("pick_max_durability_milli", 3000)))), "false_sets": VoiceWords.count(int(sts.get("false_sets", 0)), ScreenWords.w("valley.activity_stations.false_pin"))})},
				{"k": ScreenWords.w("valley.activity_stations.the_trap"), "v": ScreenWords.w("valley.activity_stations.disarmed", {"state": "set" if String(tr.get("state", "armed")) == "armed" else "sprung", "traps_disarmed": VoiceWords.count(int(sts.get("traps_disarmed", 0)), "time")})},
			]

		"royal_stables":
			var ss := horsemanship_sim.get_slot_state(slot_id)
			var mid := int(slot_rec.get("mount_id", int(ss.get("active_mount_id", 0))))
			var m := horsemanship_sim.get_mount_state(slot_id, mid)
			var sts: Dictionary = ss.get("stats", {}) as Dictionary
			return [
				{"k": ScreenWords.w("valley.activity_stations.the_warhorse"), "v": ScreenWords.w("valley.activity_stations.it", {"bond_tier": _bond_word(String(m.get("bond_tier", "steadied")))})},
				{"k": ScreenWords.w("valley.activity_stations.its_breath"), "v": _breath_word((int(m.get("stamina_milli", 0)) * 100) / maxi(1, int(m.get("stamina_max_milli", 1100))))},
				{"k": ScreenWords.w("valley.activity_stations.at_the_ring"), "v": "%s" % VoiceWords.count(int(sts.get("charges_executed", 0)), "ride")},
			]

		"war_council_table":
			var rs := retinue_sim.get_slot_state(slot_id)
			var tac := retinue_sim.compute_formation_tactics(slot_id)
			var pairs: Dictionary = rs.get("pair_rapport", {}) as Dictionary
			var banter_tot := 0
			for pk: Variant in pairs.keys():
				banter_tot += int((pairs[pk] as Dictionary).get("banter_count", 0))
			var tiles: Array[Dictionary] = [
				{"k": ScreenWords.w("valley.activity_stations.formation"), "v": ScreenWords.w("valley.activity_stations.sworn", {"short_code": _said(String(tac.get("short_code", "SHIELD_WALL"))), "active_companions": int(tac.get("active_companions", 6))})},
				{"k": ScreenWords.w("valley.activity_stations.their_heart"), "v": _said(String(rs.get("morale_state", "steady")))},
				{"k": ScreenWords.w("valley.activity_stations.it_gives"), "v": _formation_words(int(tac.get("frontal_defence_milli", 1000)), int(tac.get("charge_shock_milli", 1000)))},
				{"k": ScreenWords.w("valley.activity_stations.at_the_table"), "v": ScreenWords.w("valley.activity_stations.the_banner_is", {"count": VoiceWords.count(banter_tot, "talk"), "war_banner_near": "near" if bool(rs.get("war_banner_near", true)) else "far"})},
			]
			if band_size(slot_id) == 0:                # a stranger has nobody to order: only what the realm shows anyone
				tiles.clear()
			tiles.append_array(_realm_tiles(slot_id))
			var pdesk := _plot_desk()
			if pdesk != null:
				var pt := pdesk.tile(slot_id)
				if not pt.is_empty():
					tiles.append(pt)
			return tiles

		_: # hunters_trailhead
			var trails := wildlife_sim.get_slot_spoor_trails(slot_id)
			var bstate := wildlife_sim.get_biome_state("temperate_woodland")
			var lead_spoor := ScreenWords.w("valley.activity_stations.stag_and_wolf")
			if not trails.is_empty():
				var last_t: Dictionary = trails[trails.size() - 1] as Dictionary
				lead_spoor = "%s, %s" % [String(last_t.get("species_name", ScreenWords.w("valley.activity_stations.red_deer"))).to_lower(), _fresh_word(int(last_t.get("freshness_milli", 0)))]
			return [
				{"k": ScreenWords.w("valley.activity_stations.tracks"), "v": ScreenWords.w("valley.activity_stations.the_freshest", {"count": VoiceWords.count(trails.size(), "trail"), "lead_spoor": lead_spoor})},
				{"k": ScreenWords.w("valley.activity_stations.the_wind"), "v": ScreenWords.w("valley.activity_stations.out_of_the", {"compass_word": compass_word(wildlife_sim.wind_dir_deg)})},
				{"k": ScreenWords.w("valley.activity_stations.the_woods"), "v": ScreenWords.w("valley.activity_stations.of_game", {"herbivore_pop": VoiceWords.count(int(bstate.get("herbivore_pop", 0)) / 1000, "head", "head"), "predator_pop": VoiceWords.count(int(bstate.get("predator_pop", 0)) / 1000, "wolf", "wolves")})},
				{"k": ScreenWords.w("valley.activity_stations.the_road"), "v": ScreenWords.w("valley.activity_stations.in_a_hundred_meet_trouble", {"road_raid_pressure": int((int(bstate.get("road_raid_pressure", 0)) / 1000))})},
			]


## How many follow `slot_id`: companions who travel with them and fighters hired into their band. Without a session (the
## station on its own) the table orders the band it was built with.
func band_size(slot_id: int) -> int:
	var zzt := Time.get_ticks_usec()
	if _session == null:
		return 6
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd band_size:1951")
	return CompanionPartyModel.new(_session, slot_id).party_cards().size() + WarBandModel.new(_session, slot_id).member_cards().size()


func _refresh_modal() -> void:
	var zzt := Time.get_ticks_usec()
	if not _modal_open or not _by_id.has(_active_station_id):
		return
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd _refresh_modal:1957")
	_ensure_modal_built()
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd _refresh_modal:1958")
	var spec: Dictionary = _by_id[_active_station_id] as Dictionary
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd _refresh_modal:1959")
	var slot_rec := ensure_slot_initialized(_active_slot_id)

	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd _refresh_modal:1961")
	var facts: Array[Dictionary] = []
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd _refresh_modal:1962")
	for td: Dictionary in _build_telemetry_tiles(_active_station_id, _active_slot_id):
		facts.append({"k": _card_words(String(td["k"])), "v": _card_value(String(td["v"]))})

	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd _refresh_modal:1965")
	var choices: Array[Dictionary] = []
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd _refresh_modal:1966")
	var desk := _directive_desk() if _active_station_id == "war_council_table" else null
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd _refresh_modal:1967")
	var refusal := ""
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd _refresh_modal:1968")
	var leads_nobody := _active_station_id == "war_council_table" and band_size(_active_slot_id) == 0
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd _refresh_modal:1969")
	var pdesk := _plot_desk() if _active_station_id == "war_council_table" else null
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd _refresh_modal:1970")
	if pdesk != null and bool(slot_rec.get("plot_mode", false)):
		# Play review item 25: the plot's acts in three pages, the claimant, then the court, then the blow (17 choices
		# in one list before), and once a claimant has agreed to stand the others are no longer asked.
		var pages := {"claimant": [], "court": [], "blow": []}
		var standing := pdesk.state(_active_slot_id)
		var claimant := int(standing.get("claimant", 0))
		for o: Dictionary in pdesk.options(_active_slot_id):
			var oid := String(o["id"])
			var on := bool(o["enabled"])
			var row := {"id": PLOT_PREFIX + oid, "text": String(o["label"]), "hint": String(o["hint"]) if on else String(o["reason_text"]), "enabled": on}
			if oid.begins_with("back:"):
				if claimant != 0:
					continue
				pages["claimant"].append(row)
			elif oid.begins_with("win_"):
				var kind := oid.get_slice(":", 0)       # the three most willing of each kind (PlotDesk lists them so)
				if (pages["court"] as Array).filter(func(r: Dictionary) -> bool: return String(r["id"]).begins_with(PLOT_PREFIX + kind + ":")).size() < PLOTS_COURT_EACH:
					pages["court"].append(row)
			elif oid in ["strike", "revolt"]:
				pages["blow"].append(row)
			elif oid in ["start", "join"]:
				(pages["claimant"] as Array).push_front(row)
			else:
				pages["blow"].append(row)
		if claimant != 0:
			var cn := String(standing.get("claimant_name", ""))
			pages["claimant"].append({"id": PLOTS_PAGE + "stands", "text": pdesk.text("plot.page.claimant_stands", {"name": cn}),
				"hint": pdesk.text("plot.page.claimant_stands.hint", {"name": cn}), "enabled": false})
		var page := String(_plot_page.get(_active_slot_id, "claimant"))
		if pdesk.is_ruler(_active_slot_id):                    # a ruler has no plot of his own: what there is to say of one against him, or that there is none
			pages = {"claimant": pages["claimant"] + pages["court"] + pages["blow"], "court": [], "blow": []}
		if not pages.has(page) or (pages[page] as Array).is_empty():
			page = "claimant"
		choices.append_array(pages[page])
		for pg: String in ["claimant", "court", "blow"]:
			if pg != page and not (pages[pg] as Array).is_empty():
				choices.append({"id": PLOTS_PAGE + pg, "text": pdesk.text("plot.page." + pg), "hint": pdesk.text("plot.page.%s.hint" % [pg]), "enabled": true})
		choices.append({"id": PLOTS_BACK, "text": pdesk.text("plot.page.back"), "hint": "", "enabled": true})
	elif desk != null and bool(slot_rec.get("decree_mode", false)):
		facts = facts.filter(func(f: Dictionary) -> bool: return String(f["k"]).to_lower() in [ScreenWords.w("valley.activity_stations.the_treasury_2"), ScreenWords.w("valley.activity_stations.the_realm_2")])
		for o: Dictionary in desk.options(_active_slot_id):
			var on := bool(o["enabled"])
			if not on and String(o["id"]).contains("war") and String(o["reason_text"]).contains("Only the ruler"):
				continue            # nobody but the ruler is shown the wars they might begin
			choices.append({"id": DECREE_PREFIX + String(o["id"]), "text": String(o["label"]),
				"hint": String(o["hint"]) if on else String(o["reason_text"]), "enabled": on})
		choices.append({"id": DECREES_BACK, "text": ScreenWords.w("valley.activity_stations.back_to_the_band"), "hint": "", "enabled": true})
		# The court refuses every decree for one reason: it is said once, and there is nothing to press but the way back.
		var why := {}
		for c: Dictionary in choices:
			if String(c["id"]) != DECREES_BACK:
				why["" if bool(c["enabled"]) else String(c["hint"])] = true
		var in_force: bool = not desk.decrees_in_force(_active_slot_id).is_empty()     # then they are locked, not refused
		if why.size() == 1 and not why.has("") and not in_force:
			refusal = String(why.keys()[0])
			choices = [choices[choices.size() - 1]]
	else:
		for ad_v: Variant in (spec.get("actions", []) as Array):
			var ad: Dictionary = ad_v as Dictionary
			if leads_nobody:
				continue
			var a_id := String(ad.get("id", ""))
			if _session != null and a_id in NOT_IN_A_JOURNEY:
				continue
			var a_hint := _practice_hint(_active_slot_id, a_id, String(ad.get("hint", "")))
			var a_on := true
			if a_id == "groom_destrier" and _groom_bound() != null and not bool(_groom_bound().bound_check(_active_slot_id, "groom")["ok"]):
				a_on = false            # groomed today: the button says when it can be done again
				a_hint = _groom_bound().refusal_line(_active_slot_id, "groom")
			choices.append({"id": a_id, "text": _choice_words(String(ad.get("label", ""))), "hint": a_hint, "enabled": a_on})
		if desk != null:
			choices.append({"id": DECREES_OPEN, "text": ScreenWords.w("valley.activity_stations.realm_decrees"), "hint": ScreenWords.w("valley.activity_stations.taxes_peace_and_war_the_levy"), "enabled": true})
			choices.append({"id": WAR_STANDS, "text": ValleyWarCampaign.words("stands.choice"), "hint": ValleyWarCampaign.words("stands.choice_hint"), "enabled": true})
			if desk.is_ruler(_active_slot_id):
				choices.append({"id": ENVOYS_OPEN, "text": ValleyWarCampaign.words("envoys.choice"), "hint": ValleyWarCampaign.words("envoys.choice_hint"), "enabled": true})
		if pdesk != null:
			var ruler := pdesk.is_ruler(_active_slot_id)
			choices.append({"id": PLOTS_OPEN, "text": pdesk.text("plot.page.open.ruler" if ruler else "plot.page.open"),
				"hint": pdesk.text("plot.page.open.ruler.hint" if ruler else "plot.page.open.hint"), "enabled": true})
		if _session != null:   # P5: rank verbs used here (the decrees have their own page above)
			choices.append_array(ValleyRankVerbs.of(_session).choices_for("station:" + _active_station_id, _active_slot_id).filter(
				func(c: Dictionary) -> bool: return desk == null or not String(c["id"]).contains("decree")))
		if desk != null and desk.options(_active_slot_id).any(func(o: Dictionary) -> bool: return bool(o["enabled"])):
			var at := choices.find_custom(func(c: Dictionary) -> bool: return String(c["id"]) == DECREES_OPEN)
			choices.push_front(choices.pop_at(at))      # whoever may order the realm finds that first

	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd _refresh_modal:2056")
	var notice: Dictionary = {}
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd _refresh_modal:2057")
	var last_badge := String((slot_rec["last_badge_by_station"] as Dictionary).get(_active_station_id, ""))
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd _refresh_modal:2058")
	if last_badge != "":
		notice = {"title": _card_words(last_badge), "text": String((slot_rec["last_summary_by_station"] as Dictionary).get(_active_station_id, ""))}

	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd _refresh_modal:2061")
	var place := _session.settlement_name() if _session != null else ""
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd _refresh_modal:2062")
	_presenter.present({
		"title": String(spec["title"]),
		"subtitle": (ScreenWords.w("valley.activity_stations.the_village_green", {"place": place})) if place != "" else String(spec["sim_label"]),
		"body": (refusal if refusal != "" else ScreenWords.w("valley.activity_stations.your_word_goes_out_under_the")) if desk != null and bool(slot_rec.get("decree_mode", false)) else (String(spec["motto"]) if not leads_nobody else ScreenWords.w("screen.council_table.ruler" if desk != null and desk.is_ruler(_active_slot_id) else "screen.council_table.nobody")),
		"facts": facts,
		"notice": notice,
		"choices": choices,
		"show_hints": true,
		"realm_material": "forge_iron",
		"text_scale": _text_scale,
	})
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd _refresh_modal:2073")
	_modal_layer = _presenter.card()


## "1. Practise the parry" -> "Execute Perfect Parry & Counter": the card has no number keys.
static func _choice_words(text: String) -> String:
	var zzt := Time.get_ticks_usec()
	var re := RegEx.create_from_string("^\\s*\\d+[.)]\\s*")
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd _choice_words:2079")
	return re.sub(text, "")


## A value as a player reads it: glyph tokens ("[triangle_up]") and a leading empty bracket dropped.
static func _card_value(text: String) -> String:
	var zzt := Time.get_ticks_usec()
	var re := RegEx.create_from_string("\\s*\\[[a-z0-9_]+\\]")
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd _card_value:2085")
	var t := re.sub(text, "", true).strip_edges()
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd _card_value:2086")
	return t.replace(ScreenWords.w("valley.activity_stations.stam"), ScreenWords.w("valley.activity_stations.stamina"))


## "PERFECT PARRIES / RIPOSTES" -> "Perfect parries / ripostes": the card sets its labels in small capitals itself.
static func _card_words(text: String) -> String:
	var zzt := Time.get_ticks_usec()
	var t := text.strip_edges()
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd _card_words:2092")
	if t == "" or t != t.to_upper():
		return t
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd _card_words:2094")
	t = t.to_lower()
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd _card_words:2095")
	return t.left(1).to_upper() + t.substr(1)


# ==============================================================================
# Lossless $i64 Persistence & Deterministic SHA-256 Digest (ZERO var_to_bytes)
# ==============================================================================

func export_state_dict() -> Dictionary:
	var zzt := Time.get_ticks_usec()
	_ensure_simulators()
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd export_state_dict:2104")
	var slots_out: Dictionary = {}
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd export_state_dict:2105")
	var sids: Array[int] = []
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd export_state_dict:2106")
	for k: Variant in _slot_states.keys():
		sids.append(int(k))
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd export_state_dict:2108")
	sids.sort()
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd export_state_dict:2109")
	for sid: int in sids:
		var sr := (_slot_states[sid] as Dictionary).duplicate(true)
		sr["slot_id_i64"] = RealmRng.to_hex64(sid)
		slots_out[str(sid)] = sr

	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd export_state_dict:2114")
	var outer_raw := {
		"format": SCHEMA_FORMAT,
		"schema_version": SCHEMA_VERSION,
		"world_seed": world_seed,
		"state_tag_i64": STATION_STATE_TAG | _total_actions,
		"total_actions": _total_actions,
		"slots": slots_out,
	}
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd export_state_dict:2122")
	var encoded: Dictionary = RealmRng.encode_json_safe(outer_raw, true) as Dictionary
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd export_state_dict:2123")
	encoded["sub_sims"] = {
		"combat": combat_sim.export_state_dict(),
		"campcraft": campcraft_sim.export_state_dict(),
		"stealth": stealth_sim.export_state_dict(),
		"horsemanship": horsemanship_sim.export_state_dict(),
		"retinue": retinue_sim.export_state_dict(),
		"wildlife": wildlife_sim.export_state_dict(),
	}
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd export_state_dict:2131")
	return encoded


func import_state_dict(d: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if not (d is Dictionary):
		return {"ok": false, "error": "state_not_dict"}
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd import_state_dict:2137")
	if d.get("state_tag_i64") is int:       # the loader has decoded the whole save already (SP's S25): its big numbers stand bare
		d = RealmRng.encode_json_safe(d, true) as Dictionary
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd import_state_dict:2139")
	var outer_only: Dictionary = {}
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd import_state_dict:2140")
	for k: Variant in d.keys():
		if String(k) != "sub_sims":
			outer_only[String(k)] = d[k]
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd import_state_dict:2143")
	var dec := RealmRng.decode_json_safe_checked(outer_only)
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd import_state_dict:2144")
	if not bool(dec.get("ok", false)) or not (dec.get("value") is Dictionary):
		return {"ok": false, "error": "decode_failed:" + String(dec.get("error", ""))}

	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd import_state_dict:2147")
	var root_d: Dictionary = dec["value"] as Dictionary
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd import_state_dict:2148")
	if String(root_d.get("format", "")) != SCHEMA_FORMAT:
		return {"ok": false, "error": "invalid_schema_format"}

	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd import_state_dict:2151")
	world_seed = int(root_d.get("world_seed", world_seed))
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd import_state_dict:2152")
	_total_actions = int(root_d.get("total_actions", 0))

	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd import_state_dict:2154")
	_ensure_simulators()
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd import_state_dict:2155")
	var subs: Variant = d.get("sub_sims", {})
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd import_state_dict:2156")
	if subs is Dictionary:
		var smap: Dictionary = subs as Dictionary
		if smap.get("combat") is Dictionary:
			combat_sim.import_state_dict(smap["combat"] as Dictionary)
		if smap.get("campcraft") is Dictionary:
			campcraft_sim.import_state_dict(smap["campcraft"] as Dictionary)
		if smap.get("stealth") is Dictionary:
			stealth_sim.import_state_dict(smap["stealth"] as Dictionary)
		if smap.get("horsemanship") is Dictionary:
			horsemanship_sim.import_state_dict(smap["horsemanship"] as Dictionary)
		if smap.get("retinue") is Dictionary:
			retinue_sim.import_state_dict(smap["retinue"] as Dictionary)
		if smap.get("wildlife") is Dictionary:
			wildlife_sim.import_state_dict(smap["wildlife"] as Dictionary)

	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd import_state_dict:2171")
	_slot_states.clear()
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd import_state_dict:2172")
	var slots_in: Variant = root_d.get("slots", {})
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd import_state_dict:2173")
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
			sr.erase("slot_id_i64")
			sr["slot_id"] = sid
			for ik: String in [
				"person_id", "mount_id", "sparring_arc_idx", "sparring_weapon_idx",
				"formation_idx", "spoor_toggle", "lock_cycle", "trap_cycle",
				"last_scent_upwind_mm", "last_scent_downwind_mm", "last_sparring_sparks",
			]:
				sr[ik] = int(sr.get(ik, 0))
			if sr.get("action_counts") is Dictionary:
				var ac: Dictionary = sr["action_counts"] as Dictionary
				for ak: Variant in ac.keys():
					ac[String(ak)] = int(ac[ak])
			_slot_states[sid] = sr

	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd import_state_dict:2197")
	if _modal_open:
		_refresh_modal()

	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd import_state_dict:2200")
	return {
		"ok": true,
		"world_seed": world_seed,
		"total_actions": _total_actions,
		"slots": _slot_states.size(),
		"state_tag_i64": int(root_d.get("state_tag_i64", STATION_STATE_TAG)),
	}


func state_digest() -> String:
	var zzt := Time.get_ticks_usec()
	_ensure_simulators()
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd state_digest:2211")
	return RealmRng.hash_variant({
		"state": export_state_dict(),
		"sub_digests": {
			"combat": combat_sim.state_digest(),
			"campcraft": campcraft_sim.state_digest(),
			"stealth": stealth_sim.state_digest(),
			"horsemanship": horsemanship_sim.state_digest(),
			"retinue": retinue_sim.state_digest(),
			"wildlife": wildlife_sim.state_digest(),
		},
	})


# ------------------------------------------------------------------ words (docs/cloud/x/VOICE.md)

## An id or token said as words: "PERFECT_PARRY" -> "perfect parry".
static func _said(id: String) -> String:
	var zzt := Time.get_ticks_usec()
	return id.replace("_", " ").strip_edges().to_lower()


## How warm the camp feels, in words, never degrees.
static func _warmth_word(c: float) -> String:
	var zzt := Time.get_ticks_usec()
	if c < 0.0:
		return "freezing"
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd _warmth_word:2235")
	if c < 8.0:
		return "cold"
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd _warmth_word:2237")
	if c < 14.0:
		return "chilly"
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd _warmth_word:2239")
	if c < 20.0:
		return "mild"
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd _warmth_word:2241")
	if c < 30.0:
		return "warm"
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd _warmth_word:2243")
	return "hot"


static func _exposure_word(status: String) -> String:
	var zzt := Time.get_ticks_usec()
	return "cosy" if status == "cozy" else _said(status)


## A blade's soundness (percent) in words.
static func _soundness_word(pct: int) -> String:
	var zzt := Time.get_ticks_usec()
	if pct >= 90:
		return "sound"
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd _soundness_word:2254")
	if pct >= 60:
		return ScreenWords.w("valley.activity_stations.a_little_worn")
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd _soundness_word:2256")
	if pct >= 30:
		return "worn"
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd _soundness_word:2258")
	return ScreenWords.w("valley.activity_stations.badly_worn")


## Breath left (percent) in words.
static func _breath_word(pct: int) -> String:
	var zzt := Time.get_ticks_usec()
	if pct >= 80:
		return "fresh"
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd _breath_word:2265")
	if pct >= 50:
		return ScreenWords.w("valley.activity_stations.breathing_hard")
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd _breath_word:2267")
	if pct >= 20:
		return "winded"
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd _breath_word:2269")
	return "spent"


static func _arc_words(arc: String) -> String:
	var zzt := Time.get_ticks_usec()
	return String({"HIGH": ScreenWords.w("valley.activity_stations.from_above"), "LEFT": ScreenWords.w("valley.activity_stations.from_the_left"), "RIGHT": ScreenWords.w("valley.activity_stations.from_the_right"), "THRUST": ScreenWords.w("valley.activity_stations.with_the_point")}.get(arc, _said(arc)))


## The quarter a bearing in degrees points to: 65 -> "north-east".
static func compass_word(deg: int) -> String:
	var zzt := Time.get_ticks_usec()
	return ["north", "north-east", "east", "south-east", "south", "south-west", "west", "north-west"][posmod(roundi(float(deg) / 45.0), 8)]


## A distance in millimetres as a person paces it: whole paces, by fives.
static func paces_words(mm: int) -> String:
	var zzt := Time.get_ticks_usec()
	return VoiceWords.count(maxi(5, roundi(float(mm) / 5000.0) * 5), "pace")


static func _fresh_word(milli: int) -> String:
	var zzt := Time.get_ticks_usec()
	if milli >= 900:
		return ScreenWords.w("valley.activity_stations.gone_by_within_the_hour")
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd _fresh_word:2289")
	if milli >= 600:
		return ScreenWords.w("valley.activity_stations.gone_by_this_morning")
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd _fresh_word:2291")
	return ScreenWords.w("valley.activity_stations.a_day_old_or_more")


## How a horse takes to the one who tends it (HorsemanshipStablesSim's bond tiers).
static func _bond_word(tier: String) -> String:
	var zzt := Time.get_ticks_usec()
	return String({"skittish": ScreenWords.w("valley.activity_stations.shies_from_your_hand"), "broken": ScreenWords.w("valley.activity_stations.stands_for_you"), "steadied": ScreenWords.w("valley.activity_stations.is_easy_with_you"),
		"battle_trained": ScreenWords.w("valley.activity_stations.trusts_you"), "bonded_steed": ScreenWords.w("valley.activity_stations.comes_at_your_voice")}.get(tier, ScreenWords.w("valley.activity_stations.stands_for_you")))


## What a formation is good for, from its guard and charge (1000 = as men stand anyhow).
static func _formation_words(guard: int, charge: int) -> String:
	var zzt := Time.get_ticks_usec()
	if guard > charge:
		return ScreenWords.w("valley.activity_stations.it_holds_better_than_it_strikes")
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd _formation_words:2304")
	if charge > guard:
		return ScreenWords.w("valley.activity_stations.it_strikes_better_than_it_holds")
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd _formation_words:2306")
	return ScreenWords.w("valley.activity_stations.it_holds_as_well_as_it_strikes")


static func _full_stop(text: String) -> String:
	var zzt := Time.get_ticks_usec()
	var t := text.strip_edges()
	zzt = LoadTrace.zz(zzt, "valley_activity_stations.gd _full_stop:2311")
	return t if t == "" or t.right(1) in [".", "?", "!"] else t + "."
