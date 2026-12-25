class_name ValleySession
extends RefCounted
## Authoritative Living Valley Integrated Session Coordinator (docs/INTEGRATION_PLAN.md Step 2).
## Built 100% on canonical game/ modules:
##   - GameSession + SaveGame Format-3 single-file .rlmsav envelope (CHRN + PLYR + QDIR + TRVL + ECON + END_)
##   - DataRoot (canonical data paths) & RealmRng (zero raw RNG, lossless $i64 JSON)
##   - CommandBus + PlayerSlots + CommandOps (canonical &"buy", &"sell", &"pay", &"rest", &"accept_quest")
##   - ValleySurfaces + NeedsSim + SwimController + MaterialAudio
##   - QuestData + QuestDirector + PlayerQuestLog + ChronicleBook + NoticeFeed
## Strictly MULTIPLAYER_READY (docs/MULTIPLAYER_READY.md): ZERO player singletons; every action keyed by `player_slot: int`.

const ScreenWords := preload("res://ui/kit/screen_words.gd")
const _DataRoot = preload("res://core/data_root.gd")
const _QuestData = preload("res://quests/quest_data.gd")
const _QuestDirector = preload("res://quests/quest_director.gd")
const _PlayerQuestLog = preload("res://quests/player_quest_log.gd")
const _ChronicleBook = preload("res://ui/chronicle_book.gd")
const _ChronicleFormat = preload("res://core/chronicle_format.gd")
const _ValleyMap = preload("res://scenes/valley/valley_map.gd")
const _JourneyStart = preload("res://scenes/valley/journey_start.gd")
const _JourneyKnobs = preload("res://core/journey_knobs.gd")
const _M9Bridge = preload("res://magic/valley_m9_spell_bridge.gd")
const _SimRouter = preload("res://scenes/valley/valley_sim_command_router.gd")
const _CausalRipples = preload("res://scenes/valley/valley_causal_ripples.gd")
const _AdaptiveMusic = preload("res://polish/adaptive_music.gd")
const _InstitutionalRealmHub = preload("res://world/institutions/institutional_realm_hub.gd")
const _RealmEnterpriseHub = preload("res://world/enterprise/realm_enterprise_hub.gd")
const _RealmCivicMartialHub = preload("res://world/civic_martial/realm_civic_martial_hub.gd")
const _RealmArtisansHub = preload("res://world/artisans/realm_artisans_hub.gd")
const _RealmAgrarianHub = preload("res://world/agrarian/realm_agrarian_hub.gd")
const _RealmCourtSpectacleHub = preload("res://world/court_spectacle/realm_court_spectacle_hub.gd")

const GOOD_ORDER: Array[StringName] = [
	&"grain", &"meat_fish", &"timber", &"stone",
	&"iron", &"tools_weapons", &"cloth", &"luxury",
]

const _STRUCT_BOOL_KEYS: Array[String] = [
	"granary_burned", "granary_resupplied", "bandits_cleared", "caravan_raided", "caravan_escorted",
]
const _STRUCT_INT_KEYS: Array[String] = ["granary_condition", "burn_tick"]

var game_session: GameSession
var chronicle: Object = null
var notice_feed: NoticeFeed = null
var valley_map: _ValleyMap
var quest_data: _QuestData
var quest_director: _QuestDirector
var quest_log: _PlayerQuestLog
var needs: NeedsSim
var audio: MaterialAudio
var surfaces: ValleySurfaces
var swim: SwimController
var m9_world: M9WorldState = null
var m9_spell_bridge: _M9Bridge = null
var livelihoods: LivelihoodsSession = null
var m13_session: M13Session = null
var weather_sim: WeatherClimateSim = null
var weather_override_state: String = ""
var post_m14: PostM14Session = null
var _post_m14_seeded: bool = false
var _post_m14_epoch_captured: bool = false

var theme_id: String = ThemeData.DEFAULT_ID
var player_needs_mode: StringName = NeedsSim.MODE_WET_COLD
var preset_name: String = "old_empire"
var pack_preset: Dictionary = {}        # V173: a mod's world preset, whole, so that the journey lasts without the mod (saved)
var place_lands: Dictionary = {}        # cloud CT: the open country's places by settlement id, for their prices (LandWorth.bind; not saved)
var own_rules: Dictionary = {}          # the rows the player changed in New Journey (saved; the world's own come from preset_name)
var site_plans_rev := 2                 # which published build's planner made the dungeons of a save that has no plans (SiteKept)
var rules_kept := true                  # false: loaded from a save older than the rules field; it plays on by the rules it had
var world_seed: int = 1
## The seed of the home valley's ground, plots and growth (Belorgard, hamlet 0). It is one hand-made place, HOME_LAND, in every
## journey begun with the country off since 2026-12-22; the journey's own seed still makes its history, people and other towns. A save without the
## field was played on the ground of its own world_seed and keeps that.
const HOME_LAND := 1
var home_land_seed: int = HOME_LAND
## Which country lies round this journey's valley (RegionSwitch): decided when it is begun, then only read. A save without it stays
## in the old valley. 0 = the near country of a few hamlets, 1 = the wide one with a real town and a real, far city
## (docs/slice/region/PLAN_FORMAT.md section 13).
var country_rev: int = RegionSwitch.for_new()
## What that ground wears in this world's climate (HomeLand): "" the temperate meadow it was made in, else a land's id. Decided when a
## journey is begun; a save without the field keeps the meadow it was played on.
const HomeLandT := preload("res://world/region/home_land.gd")
var home_land := ""
## Whether this journey was begun when places had a land of their own (LandOf); one from before keeps the words it had.
var lands_told := true
const LandOf := preload("res://world/region/land_of.gd")
## Which state of the home valley's ground a save was made on. Whoever changes that ground raises it by one in the same commit and
## names his squares in ValleySitePlan.MOVED_GROUND. A save with a lower number (none = 0: every journey released up to 2026-12-22)
## has who and what stood there set on the ground of today, once (ValleyWorld.settled); the next save carries this number.
const GROUND_REV := VoxelTerrainField.NEWEST_REV
## The number the home valley's cells are made by, kept for the journey's whole life: begun before the natural slopes (under 2), it
## stays on its stepped ground, to the last cell (VoxelTerrainField.land_rev). A save without the field is of the ground its ground_rev says.
var home_land_rev: int = GROUND_REV
var ground_rev: int = GROUND_REV               # what a save writes
var saved_ground_rev: int = GROUND_REV         # what the save this journey was loaded from said
var saved_country_shape: int = RegionDesign.VERSION    # the shape of the country (RegionDesign.VERSION) that save was made on
var plants_rev: int = KeptPlaces.REV           # whose plants he has walked among (a save without the number: older ones)
var kept_places: Array[Vector3] = []           # [x, z, radius]: no plant takes root here in this journey (KeptPlaces)
var jump_in_year: int = 2
var active_settlement_id: int = 0
var slot_locations: Dictionary = {}       # player_slot: int -> settlement_id: int
## The walked world's word on the roads, set by ValleyRoadTravel while a valley is up (not saved): `road_gate` () ->
## why nobody can travel ("" when they can), `road_trip` (slot, settlement id) -> the trip itself, body and all.
var road_gate := Callable()
var road_trip := Callable()
var structure_states: Dictionary = {}     # settlement_id: int -> {granary_burned, granary_condition, ...}
var deed_history: Array[Dictionary] = []
var voxel_hashes: Dictionary = {}         # settlement_id: int -> String (updated by ValleyWorld)
var last_voxel_state_summary: Dictionary = {}
## What the New Journey wizard handed this session (WS1): {mode, background, adopt_person, opening, start,
## wizard_state_hash, adopted_wizard_chronicle}. Empty for quick launches and old saves. Saved in TRVL as `journey`.
var journey: Dictionary = {}

## WS5 (docs/slice/ws5-deeds/README.md): Belorgard's people and the deed path (crime, witnesses, rumours, the watch),
## and the notice board's quest loop (QuestDirector + SituationDensityDirector/M5BeatEngine). Both follow sync_all.
var deeds: ValleyDeeds = null
var quest_board: ValleyQuestBoard = null
## Lane M: the realm watch (heralds, levy, refugees, refresh of realm snapshots), daily on the living clock.
var realm_watch: RealmWatch = null

var _valley_adapter: _ValleyStateSaveAdapter
var _econ_adapter: _EconSaveAdapter

## WS7: the valley's per-slot economy and progression, bound into the hub and saved with the session.
var progression: ProgressionWorld = null
var purse: ValleyPurse = null
var player_save: ValleyEconomySave.PlayerAdapter = null
var _ledger_adapter: ValleyEconomySave.LedgerAdapter = null
var _progress_adapter: ValleyEconomySave.ProgressAdapter = null
var _progression_chronicle_bound := false
## Built on first use by ensure_hub_models(): the Council's counting houses and the Crime page's ledger.
var hub_m8: M8Session = null
var hub_cc: CcSession = null
var maritime_sim: MaritimeShippingSim = null
var shipyard_sim: ShipyardArmadaSim = null
var campcraft_sim: CampcraftHearthSim = null
var gather_sim: SgSession = null
var election_sim: ElectionCampaignSim = null
var _staged_maritime_state: Dictionary = {}
var _staged_shipyard_state: Dictionary = {}
var _staged_campcraft_state: Dictionary = {}
var _staged_gather_state: Dictionary = {}
var _staged_election_state: Dictionary = {}
var _gather_seq_by_slot: Dictionary = {}
var _staged_extended: Dictionary = {}
## Extended pure-headless subsystems wired onto ValleySession (lazy-initialized on first use; persisted via ValleyExtendedSave).
var heist_sim: LockpickTrapStealthSim = null
var codex: WorldCodexModel = null
var horsemanship_sim: HorsemanshipStablesSim = null
var retinue_sim: CompanionRetinueSim = null
var ecology_sim: WildlifeEcologySim = null
var puzzle_engine: DungeonPuzzleEngine = null
var boss_sim: BossEncounterSim = null
var astronomy_sim: AstronomyOmensSim = null
var lair_sim: LairSim = null
var institutions_hub: Object = null
var enterprise_hub: Object = null
var civic_martial_hub: Object = null
var artisans_hub: Object = null
var agrarian_hub: Object = null
var court_spectacle_hub: Object = null
var autosave_manager: AutosaveManager = null
var before_save := Callable()              # set by the clock that runs this session
var prefs_store: ClientPrefsStore = null
var input_binder: InputBinder = null
var telemetry: BalanceTelemetryLog = null
var hardship_imprints_by_slot: Dictionary = {}   # player_slot: int -> {events, traits, barks, imprint}
var _data_packs_fingerprint_loaded: String = ""
## P5: the realm's directive desk (raise/lower taxes, seek peace, muster, raise walls), built on first use.
var _directive_desk: DirectiveDesk = null
var _plot_desk: PlotDesk = null
## P5: the Council page's notables and rank-gated political verbs (built with the hub models).
var hub_notables: NotablesV2Sim = null
var hub_political: PoliticalActions = null
var sim_router: _SimRouter = null
var trade_flow: ValleyTradeFlow = null       # cloud W: what a player trades moves the Chronicle's stock and prices
var _quest_data_theme_id: String = ""
var music_director: AdaptiveMusicDirector = null
var _owns_music_director: bool = false
## Site dungeons (docs/slice/site-dungeons/WIRING.md items 1-4): cached live Chronicle / region roster
## and per-(slot, site_id) notice-surfacing dedup ledger (pure headless; no 3D or rendering).
var site_dungeon_roster: Dictionary = {}
var _site_dungeon_hooks_surfaced: Dictionary = {}
## Per-slot fast-travel & road-encounter log (persisted per slot in TRVL; capped to 32 entries per slot).
var travel_history_by_slot: Dictionary = {}


func _init() -> void:
	var zzt := Time.get_ticks_usec()
	valley_map = _ValleyMap.new()
	zzt = LoadTrace.zz(zzt, "valley_session.gd _init:192")
	quest_data = _QuestData.new()
	zzt = LoadTrace.zz(zzt, "valley_session.gd _init:193")
	_rebuild_subsystems(1)


## P1 perf (round five, wave7 P24): called once the valley that owns this session is freed. Its subsystems hold
## the session (adapters, bound callables) and each other, so the graph was a ring of reference cycles and every
## valley's session (about 125 MB) outlived it. Dropping the session's own object members breaks them.
func release() -> void:
	var zzt := Time.get_ticks_usec()
	_p5_jobs.clear()
	zzt = LoadTrace.zz(zzt, "valley_session.gd release:201")
	_p5_stop_pump()
	zzt = LoadTrace.zz(zzt, "valley_session.gd release:202")
	site_dungeon_roster = {}
	zzt = LoadTrace.zz(zzt, "valley_session.gd release:203")
	_site_dungeon_hooks_surfaced = {}
	zzt = LoadTrace.zz(zzt, "valley_session.gd release:204")
	travel_history_by_slot = {}
	zzt = LoadTrace.zz(zzt, "valley_session.gd release:205")
	hardship_imprints_by_slot = {}
	zzt = LoadTrace.zz(zzt, "valley_session.gd release:206")
	_staged_extended = {}
	zzt = LoadTrace.zz(zzt, "valley_session.gd release:207")
	if music_director != null and is_instance_valid(music_director):
		if _owns_music_director:
			music_director.teardown(true)
			if music_director.get_parent() != null:
				music_director.get_parent().remove_child(music_director)
			music_director.free()
	zzt = LoadTrace.zz(zzt, "valley_session.gd release:213")
	music_director = null
	zzt = LoadTrace.zz(zzt, "valley_session.gd release:214")
	_owns_music_director = false
	zzt = LoadTrace.zz(zzt, "valley_session.gd release:215")
	for pr: Dictionary in get_property_list():
		if int(pr["usage"]) & PROPERTY_USAGE_SCRIPT_VARIABLE != 0 and int(pr["type"]) == TYPE_OBJECT:
			set(pr["name"], null)


func _rebuild_subsystems(seed_val: int) -> void:
	var zzt := Time.get_ticks_usec()
	game_session = GameSession.new(seed_val, "", true)
	zzt = LoadTrace.zz(zzt, "valley_session.gd _rebuild_subsystems:222")
	game_session.set_threads(4)
	zzt = LoadTrace.zz(zzt, "valley_session.gd _rebuild_subsystems:223")
	chronicle = game_session.chronicle
	zzt = LoadTrace.zz(zzt, "valley_session.gd _rebuild_subsystems:224")
	notice_feed = game_session.notice_feed
	zzt = LoadTrace.zz(zzt, "valley_session.gd _rebuild_subsystems:225")
	quest_director = _QuestDirector.new(quest_data, seed_val)
	zzt = LoadTrace.zz(zzt, "valley_session.gd _rebuild_subsystems:226")
	quest_log = _PlayerQuestLog.new()
	zzt = LoadTrace.zz(zzt, "valley_session.gd _rebuild_subsystems:227")
	needs = NeedsSim.new(NeedsSim.MODE_WET_COLD)
	zzt = LoadTrace.zz(zzt, "valley_session.gd _rebuild_subsystems:228")
	audio = MaterialAudio.new()
	zzt = LoadTrace.zz(zzt, "valley_session.gd _rebuild_subsystems:229")
	surfaces = ValleySurfaces.new(seed_val, needs, audio, game_session.slots, game_session.bus)
	zzt = LoadTrace.zz(zzt, "valley_session.gd _rebuild_subsystems:230")
	swim = SwimController.new()
	zzt = LoadTrace.zz(zzt, "valley_session.gd _rebuild_subsystems:231")
	weather_sim = WeatherClimateSim.new(seed_val, "temperate_meadow", 720, true)
	zzt = LoadTrace.zz(zzt, "valley_session.gd _rebuild_subsystems:232")
	weather_override_state = ""
	zzt = LoadTrace.zz(zzt, "valley_session.gd _rebuild_subsystems:233")
	telemetry = BalanceTelemetryLog.new(false, seed_val)
	zzt = LoadTrace.zz(zzt, "valley_session.gd _rebuild_subsystems:234")
	hardship_imprints_by_slot = {}
	zzt = LoadTrace.zz(zzt, "valley_session.gd _rebuild_subsystems:235")
	_staged_extended = {}
	zzt = LoadTrace.zz(zzt, "valley_session.gd _rebuild_subsystems:236")
	_data_packs_fingerprint_loaded = ""
	zzt = LoadTrace.zz(zzt, "valley_session.gd _rebuild_subsystems:237")
	heist_sim = null
	zzt = LoadTrace.zz(zzt, "valley_session.gd _rebuild_subsystems:238")
	codex = null
	zzt = LoadTrace.zz(zzt, "valley_session.gd _rebuild_subsystems:239")
	horsemanship_sim = null
	zzt = LoadTrace.zz(zzt, "valley_session.gd _rebuild_subsystems:240")
	retinue_sim = null
	zzt = LoadTrace.zz(zzt, "valley_session.gd _rebuild_subsystems:241")
	ecology_sim = null
	zzt = LoadTrace.zz(zzt, "valley_session.gd _rebuild_subsystems:242")
	puzzle_engine = null
	zzt = LoadTrace.zz(zzt, "valley_session.gd _rebuild_subsystems:243")
	boss_sim = null
	zzt = LoadTrace.zz(zzt, "valley_session.gd _rebuild_subsystems:244")
	astronomy_sim = null
	zzt = LoadTrace.zz(zzt, "valley_session.gd _rebuild_subsystems:245")
	lair_sim = null
	zzt = LoadTrace.zz(zzt, "valley_session.gd _rebuild_subsystems:246")
	institutions_hub = null
	zzt = LoadTrace.zz(zzt, "valley_session.gd _rebuild_subsystems:247")
	enterprise_hub = null
	zzt = LoadTrace.zz(zzt, "valley_session.gd _rebuild_subsystems:248")
	civic_martial_hub = null
	zzt = LoadTrace.zz(zzt, "valley_session.gd _rebuild_subsystems:249")
	artisans_hub = null
	zzt = LoadTrace.zz(zzt, "valley_session.gd _rebuild_subsystems:250")
	agrarian_hub = null
	zzt = LoadTrace.zz(zzt, "valley_session.gd _rebuild_subsystems:251")
	court_spectacle_hub = null
	zzt = LoadTrace.zz(zzt, "valley_session.gd _rebuild_subsystems:252")
	_valley_adapter = _ValleyStateSaveAdapter.new(self)
	zzt = LoadTrace.zz(zzt, "valley_session.gd _rebuild_subsystems:253")
	_econ_adapter = _EconSaveAdapter.new(self)
	zzt = LoadTrace.zz(zzt, "valley_session.gd _rebuild_subsystems:254")
	_ledger_adapter = ValleyEconomySave.LedgerAdapter.new(self)
	zzt = LoadTrace.zz(zzt, "valley_session.gd _rebuild_subsystems:255")
	_progress_adapter = ValleyEconomySave.ProgressAdapter.new(self)
	zzt = LoadTrace.zz(zzt, "valley_session.gd _rebuild_subsystems:256")
	if player_save == null:
		player_save = ValleyEconomySave.PlayerAdapter.new()
	zzt = LoadTrace.zz(zzt, "valley_session.gd _rebuild_subsystems:258")
	player_save.pre_save = Callable(self, &"reconcile_purses")
	zzt = LoadTrace.zz(zzt, "valley_session.gd _rebuild_subsystems:259")
	if purse == null:
		purse = ValleyPurse.new()
	zzt = LoadTrace.zz(zzt, "valley_session.gd _rebuild_subsystems:261")
	purse.bind(surfaces, m9_world.item_ledger if m9_world != null else null, progression)

	zzt = LoadTrace.zz(zzt, "valley_session.gd _rebuild_subsystems:263")
	_wire_live_hooks()
	zzt = LoadTrace.zz(zzt, "valley_session.gd _rebuild_subsystems:264")
	_register_session_subsystems()
	zzt = LoadTrace.zz(zzt, "valley_session.gd _rebuild_subsystems:265")
	DungeonBarrowSave.register(self)  # WS8b: the barrow's occupants (DUNG), applied when ValleyWorld mounts the barrow
	zzt = LoadTrace.zz(zzt, "valley_session.gd _rebuild_subsystems:266")
	OrientationLine.register(self)  # prod-quest: the orientation questline "The Road In" (PLYR, per slot)
	zzt = LoadTrace.zz(zzt, "valley_session.gd _rebuild_subsystems:267")
	RegionLay.register(self)  # what the country was laid from, kept with the save (TRVL "region_lay")
	zzt = LoadTrace.zz(zzt, "valley_session.gd _rebuild_subsystems:268")
	SiteDungeonSave.register(self)  # site dungeons: per-site + per-slot state (DUNG "site_dungeons")
	zzt = LoadTrace.zz(zzt, "valley_session.gd _rebuild_subsystems:269")
	_bind_theme_exchange()  # B5: the rebuilt market follows the theme's exchange rule
	zzt = LoadTrace.zz(zzt, "valley_session.gd _rebuild_subsystems:270")
	site_dungeon_roster = {}
	zzt = LoadTrace.zz(zzt, "valley_session.gd _rebuild_subsystems:271")
	_site_dungeon_hooks_surfaced = {}
	zzt = LoadTrace.zz(zzt, "valley_session.gd _rebuild_subsystems:272")
	travel_history_by_slot = {}


func _wire_live_hooks() -> void:
	var zzt := Time.get_ticks_usec()
	notice_feed = game_session.notice_feed
	zzt = LoadTrace.zz(zzt, "valley_session.gd _wire_live_hooks:277")
	surfaces.slots = game_session.slots
	zzt = LoadTrace.zz(zzt, "valley_session.gd _wire_live_hooks:278")
	surfaces.bus = game_session.bus
	zzt = LoadTrace.zz(zzt, "valley_session.gd _wire_live_hooks:279")
	quest_director.attach_notice_feed(notice_feed)
	zzt = LoadTrace.zz(zzt, "valley_session.gd _wire_live_hooks:280")
	quest_log.attach_notice_feed(notice_feed)
	zzt = LoadTrace.zz(zzt, "valley_session.gd _wire_live_hooks:281")
	if sim_router == null:
		sim_router = _SimRouter.new(self)
	zzt = LoadTrace.zz(zzt, "valley_session.gd _wire_live_hooks:283")
	game_session.bus.sim_sink = sim_router.on_bus_sim_command
	zzt = LoadTrace.zz(zzt, "valley_session.gd _wire_live_hooks:284")
	if trade_flow == null:
		trade_flow = ValleyTradeFlow.new(self)
	zzt = LoadTrace.zz(zzt, "valley_session.gd _wire_live_hooks:286")
	trade_flow.bind(surfaces)
	zzt = LoadTrace.zz(zzt, "valley_session.gd _wire_live_hooks:287")
	quest_director.bind_command_bus(game_session.bus, quest_log, Callable(self, &"_current_chronicle_tick"))
	zzt = LoadTrace.zz(zzt, "valley_session.gd _wire_live_hooks:288")
	if livelihoods != null:
		livelihoods.bind_notice_feed(notice_feed)
		livelihoods.bind_chronicle(chronicle)
		livelihoods.needs_disease.needs_sim = needs
		livelihoods.settlement_id = active_settlement_id if active_settlement_id != 0 else 1
		if swim != null and livelihoods.water_field != null and not swim.water_query.is_valid():
			swim.water_query = livelihoods.water_field.query_world_y
	zzt = LoadTrace.zz(zzt, "valley_session.gd _wire_live_hooks:295")
	if progression != null:                    # a load brings a new feed: skills, factions, companions, houses told the old one
		progression.attach_notice_feed(notice_feed)
	zzt = LoadTrace.zz(zzt, "valley_session.gd _wire_live_hooks:297")
	if m13_session != null:
		m13_session.attach_notice_feed(notice_feed)
		if hub_notables != null:
			m13_session.bind_notables(hub_notables, hub_political)
		if hub_m8 != null and hub_m8.travel != null:
			m13_session.bind_travel(hub_m8.travel)
	zzt = LoadTrace.zz(zzt, "valley_session.gd _wire_live_hooks:303")
	if post_m14 != null:
		post_m14.notice_feed = notice_feed
		post_m14.religion.notice_feed = notice_feed
		post_m14.mind_magic.notice_feed = notice_feed
		post_m14.epoch.notice_feed = notice_feed
		post_m14.culture_feudal.notice_feed = notice_feed
		if m9_world != null:
			post_m14.law_morph = m9_world.caster_law_morph
			post_m14.mind_magic.law_morph = m9_world.caster_law_morph
	zzt = LoadTrace.zz(zzt, "valley_session.gd _wire_live_hooks:312")
	_sync_purse_mirrors()


func _rebuild_m9_m11_m13(seed_val: int) -> void:
	var zzt := Time.get_ticks_usec()
	m9_world = M9WorldState.new(seed_val)
	zzt = LoadTrace.zz(zzt, "valley_session.gd _rebuild_m9_m11_m13:317")
	m9_spell_bridge = _M9Bridge.new(seed_val, m9_world.spell_composer, m9_world.caster_law_morph)
	zzt = LoadTrace.zz(zzt, "valley_session.gd _rebuild_m9_m11_m13:318")
	m9_spell_bridge.bind_m9_world(m9_world)
	zzt = LoadTrace.zz(zzt, "valley_session.gd _rebuild_m9_m11_m13:319")
	livelihoods = LivelihoodsSession.new(seed_val, player_needs_mode, notice_feed, null, chronicle)
	zzt = LoadTrace.zz(zzt, "valley_session.gd _rebuild_m9_m11_m13:320")
	livelihoods.needs_disease.needs_sim = needs
	zzt = LoadTrace.zz(zzt, "valley_session.gd _rebuild_m9_m11_m13:321")
	livelihoods.needs_disease.set_mode(player_needs_mode)
	zzt = LoadTrace.zz(zzt, "valley_session.gd _rebuild_m9_m11_m13:322")
	m13_session = M13Session.new(seed_val, {
		"craft_data": m9_world.craft_data,
		"item_ledger": m9_world.item_ledger,
		"armour": m9_world.armour,
		"combat": m9_world.combat,
		"spell_composer": m9_world.spell_composer,
		"notice_feed": notice_feed,
	})
	zzt = LoadTrace.zz(zzt, "valley_session.gd _rebuild_m9_m11_m13:330")
	post_m14 = PostM14Session.new(seed_val, {
		"notice_feed": notice_feed,
		"law_morph": m9_world.caster_law_morph,
	})
	zzt = LoadTrace.zz(zzt, "valley_session.gd _rebuild_m9_m11_m13:334")
	progression = ProgressionWorld.new(seed_val)
	zzt = LoadTrace.zz(zzt, "valley_session.gd _rebuild_m9_m11_m13:335")
	progression.attach_notice_feed(notice_feed)
	zzt = LoadTrace.zz(zzt, "valley_session.gd _rebuild_m9_m11_m13:336")
	_progression_chronicle_bound = false
	zzt = LoadTrace.zz(zzt, "valley_session.gd _rebuild_m9_m11_m13:337")
	hub_m8 = null
	zzt = LoadTrace.zz(zzt, "valley_session.gd _rebuild_m9_m11_m13:338")
	hub_cc = null
	zzt = LoadTrace.zz(zzt, "valley_session.gd _rebuild_m9_m11_m13:339")
	maritime_sim = null
	zzt = LoadTrace.zz(zzt, "valley_session.gd _rebuild_m9_m11_m13:340")
	shipyard_sim = null
	zzt = LoadTrace.zz(zzt, "valley_session.gd _rebuild_m9_m11_m13:341")
	campcraft_sim = null
	zzt = LoadTrace.zz(zzt, "valley_session.gd _rebuild_m9_m11_m13:342")
	gather_sim = null
	zzt = LoadTrace.zz(zzt, "valley_session.gd _rebuild_m9_m11_m13:343")
	election_sim = null
	zzt = LoadTrace.zz(zzt, "valley_session.gd _rebuild_m9_m11_m13:344")
	_staged_maritime_state = {}
	zzt = LoadTrace.zz(zzt, "valley_session.gd _rebuild_m9_m11_m13:345")
	_staged_shipyard_state = {}
	zzt = LoadTrace.zz(zzt, "valley_session.gd _rebuild_m9_m11_m13:346")
	_staged_campcraft_state = {}
	zzt = LoadTrace.zz(zzt, "valley_session.gd _rebuild_m9_m11_m13:347")
	_staged_gather_state = {}
	zzt = LoadTrace.zz(zzt, "valley_session.gd _rebuild_m9_m11_m13:348")
	_staged_election_state = {}
	zzt = LoadTrace.zz(zzt, "valley_session.gd _rebuild_m9_m11_m13:349")
	_gather_seq_by_slot = {}
	zzt = LoadTrace.zz(zzt, "valley_session.gd _rebuild_m9_m11_m13:350")
	hub_notables = null
	zzt = LoadTrace.zz(zzt, "valley_session.gd _rebuild_m9_m11_m13:351")
	hub_political = null
	zzt = LoadTrace.zz(zzt, "valley_session.gd _rebuild_m9_m11_m13:352")
	if purse == null:
		purse = ValleyPurse.new()
	zzt = LoadTrace.zz(zzt, "valley_session.gd _rebuild_m9_m11_m13:354")
	purse.bind(surfaces, m9_world.item_ledger, progression)
	zzt = LoadTrace.zz(zzt, "valley_session.gd _rebuild_m9_m11_m13:355")
	_sync_purse_mirrors()
	zzt = LoadTrace.zz(zzt, "valley_session.gd _rebuild_m9_m11_m13:356")
	_post_m14_seeded = false
	zzt = LoadTrace.zz(zzt, "valley_session.gd _rebuild_m9_m11_m13:357")
	_post_m14_epoch_captured = false


func _sync_purse_mirrors() -> void:
	var zzt := Time.get_ticks_usec()
	if purse == null:
		return
	zzt = LoadTrace.zz(zzt, "valley_session.gd _sync_purse_mirrors:363")
	purse.bind_extended({
		"hub_m8": hub_m8,
		"maritime": maritime_sim,
		"shipyard": shipyard_sim,
		"hub_cc": hub_cc,
		"family": livelihoods.family if livelihoods != null else null,
		"political": hub_political,
		"m13_civic": m13_session.civic_mod if m13_session != null else null,
	})


## Syncs SwimController carried armour mass for `player_slot` from equipped ItemLedger / M9ArmourMaterials gear.
func sync_swim_armour_mass(player_slot: int) -> float:
	var zzt := Time.get_ticks_usec()
	if swim == null or not swim.has_slot(player_slot):
		return 0.0
	zzt = LoadTrace.zz(zzt, "valley_session.gd sync_swim_armour_mass:378")
	var mass_kg := 0.0
	zzt = LoadTrace.zz(zzt, "valley_session.gd sync_swim_armour_mass:379")
	if m9_world != null and m9_world.item_ledger != null and m9_world.item_ledger.is_slot_active(player_slot):
		var st := m9_world.item_ledger.slot_state(player_slot)
		var eq: Variant = st.get("equipment", {})
		if eq is Dictionary:
			for slot_key: Variant in (eq as Dictionary).keys():
				var iid := int((eq as Dictionary)[slot_key])
				if iid > 0:
					var it: ItemModel = m9_world.item_ledger.get_item(player_slot, iid)
					if it != null:
						mass_kg += maxf(0.0, float(it.weight_kg))
	zzt = LoadTrace.zz(zzt, "valley_session.gd sync_swim_armour_mass:389")
	if mass_kg <= 0.0 and m9_world != null and m9_world.armour != null and m9_world.armour.has_slot(player_slot):
		var a_st := m9_world.armour.get_slot_armour(player_slot)
		var pieces: Variant = a_st.get("pieces", {})
		if pieces is Dictionary:
			mass_kg = float((pieces as Dictionary).size()) * 2.5
	zzt = LoadTrace.zz(zzt, "valley_session.gd sync_swim_armour_mass:394")
	swim.set_armour_mass(player_slot, clampf(mass_kg, 0.0, 60.0))
	zzt = LoadTrace.zz(zzt, "valley_session.gd sync_swim_armour_mass:395")
	return mass_kg


## B5: the active theme's exchange rule (economy/exchange.json) decides how the market is paid: barter routes the
## market's buys and sales through the theme's goods ledger, anything else leaves the coin rules as they are.
func _bind_theme_exchange() -> void:
	var zzt := Time.get_ticks_usec()
	if surfaces != null:
		surfaces.exchange = ThemeSitesLedger.of(self) if ThemeSitesLedger.is_barter() else null


func set_theme_id(p_theme_id: String) -> String:
	var zzt := Time.get_ticks_usec()
	var norm := ThemeData.normalize(p_theme_id)
	zzt = LoadTrace.zz(zzt, "valley_session.gd set_theme_id:407")
	theme_id = norm
	zzt = LoadTrace.zz(zzt, "valley_session.gd set_theme_id:408")
	ThemeData.set_active(norm)
	zzt = LoadTrace.zz(zzt, "valley_session.gd set_theme_id:409")
	if game_session != null:
		game_session.theme_id = norm
	zzt = LoadTrace.zz(zzt, "valley_session.gd set_theme_id:411")
	_bind_theme_exchange()
	zzt = LoadTrace.zz(zzt, "valley_session.gd set_theme_id:412")
	if quest_data != null and (not quest_data.loaded or _quest_data_theme_id != norm):
		if quest_data.load_all():
			_quest_data_theme_id = norm
	zzt = LoadTrace.zz(zzt, "valley_session.gd set_theme_id:415")
	return theme_id


func set_player_needs_mode(mode: StringName) -> StringName:
	var zzt := Time.get_ticks_usec()
	var eff := FullNeedsDiseaseSim.MODE_WET_COLD
	zzt = LoadTrace.zz(zzt, "valley_session.gd set_player_needs_mode:420")
	if mode == FullNeedsDiseaseSim.MODE_OFF or String(mode) == "off":
		eff = FullNeedsDiseaseSim.MODE_OFF
	elif mode == FullNeedsDiseaseSim.MODE_FULL or String(mode) == "full":
		eff = FullNeedsDiseaseSim.MODE_FULL
	else:
		eff = FullNeedsDiseaseSim.MODE_WET_COLD
	zzt = LoadTrace.zz(zzt, "valley_session.gd set_player_needs_mode:426")
	player_needs_mode = eff
	zzt = LoadTrace.zz(zzt, "valley_session.gd set_player_needs_mode:427")
	if livelihoods != null:
		livelihoods.needs_disease.needs_sim = needs
		livelihoods.needs_disease.set_mode(eff)
	elif needs != null:
		needs.set_mode(NeedsSim.MODE_OFF if eff == FullNeedsDiseaseSim.MODE_OFF else NeedsSim.MODE_WET_COLD)
	zzt = LoadTrace.zz(zzt, "valley_session.gd set_player_needs_mode:432")
	return player_needs_mode


func attach_m9_m11_m13_audio(sb: SoundBank, bridge: WorldAudioBridge = null) -> void:
	var zzt := Time.get_ticks_usec()
	if m9_world != null:
		if sb != null:
			m9_world.attach_sound_bank(sb)
		if bridge != null:
			m9_world.attach_audio_bridge(bridge)
	zzt = LoadTrace.zz(zzt, "valley_session.gd attach_m9_m11_m13_audio:441")
	if livelihoods != null and sb != null:
		livelihoods.bind_sound_bank(sb)
	zzt = LoadTrace.zz(zzt, "valley_session.gd attach_m9_m11_m13_audio:443")
	if m13_session != null and sb != null:
		m13_session.attach_sound_bank(sb)


func detach_m9_m11_m13_audio() -> void:
	var zzt := Time.get_ticks_usec()
	if m9_world != null:
		m9_world.detach_audio()
	zzt = LoadTrace.zz(zzt, "valley_session.gd detach_m9_m11_m13_audio:450")
	if livelihoods != null:
		livelihoods.bind_sound_bank(null)
	zzt = LoadTrace.zz(zzt, "valley_session.gd detach_m9_m11_m13_audio:452")
	if m13_session != null:
		m13_session.detach_audio()


## Lazily creates & initializes the authoritative M14 AdaptiveMusicDirector backend (pure headless/audio state machine).
func ensure_music_director(
	listener_slot: int = 0,
	prefs: ClientPrefsStore = null,
	sound_bank: SoundBank = null
) -> AdaptiveMusicDirector:
	if music_director == null or not is_instance_valid(music_director):
		music_director = _AdaptiveMusic.new()
		_owns_music_director = true
		music_director.setup(sound_bank, prefs, maxi(0, listener_slot), world_seed ^ 14014)
	else:
		if sound_bank != null:
			music_director.bind_sound_bank(sound_bank)
		if prefs != null:
			music_director.bind_prefs(prefs, maxi(0, listener_slot))
		else:
			music_director.set_listener_slot(maxi(0, listener_slot))
	return music_director


## Attaches an externally owned AdaptiveMusicDirector (e.g. mounted inside a scene tree) without taking ownership.
func bind_music_director(director: AdaptiveMusicDirector) -> void:
	var zzt := Time.get_ticks_usec()
	if music_director != null and is_instance_valid(music_director) and music_director != director and _owns_music_director:
		music_director.teardown(true)
		if music_director.get_parent() != null:
			music_director.get_parent().remove_child(music_director)
		music_director.free()
	zzt = LoadTrace.zz(zzt, "valley_session.gd bind_music_director:483")
	music_director = director
	zzt = LoadTrace.zz(zzt, "valley_session.gd bind_music_director:484")
	_owns_music_director = false


## Evaluates AdaptiveMusicDirector mood against live ValleySession world state (settlement, siege threat, weather).
func sync_music_context(player_slot: int = 0, ctx: Dictionary = {}, delta: float = 0.0) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var md := ensure_music_director(player_slot)
	zzt = LoadTrace.zz(zzt, "valley_session.gd sync_music_context:490")
	var merged := ctx.duplicate(true)
	zzt = LoadTrace.zz(zzt, "valley_session.gd sync_music_context:491")
	var sid := int(slot_locations.get(player_slot, active_settlement_id))
	zzt = LoadTrace.zz(zzt, "valley_session.gd sync_music_context:492")
	var explicit_place := (
		merged.has("in_settlement")
		or bool(merged.get("in_tavern", false))
		or bool(merged.get("in_dungeon", false))
		or bool(merged.get("in_dark_place", merged.get("dark_place", false)))
	)
	zzt = LoadTrace.zz(zzt, "valley_session.gd sync_music_context:498")
	if not explicit_place:
		merged["in_settlement"] = sid > 0
	zzt = LoadTrace.zz(zzt, "valley_session.gd sync_music_context:500")
	var threat := float(merged.get("threat", 0.0))
	zzt = LoadTrace.zz(zzt, "valley_session.gd sync_music_context:501")
	if not is_finite(threat):
		threat = 0.0
	zzt = LoadTrace.zz(zzt, "valley_session.gd sync_music_context:503")
	if hub_m8 != null and hub_m8.civic != null and sid > 0 and hub_m8.civic.fortifications.has(sid):
		var fort_v: Variant = hub_m8.civic.fortifications[sid]
		if fort_v is Dictionary and bool((fort_v as Dictionary).get("under_siege", false)):
			threat = maxf(threat, 0.72)
	zzt = LoadTrace.zz(zzt, "valley_session.gd sync_music_context:507")
	merged["threat"] = clampf(threat, 0.0, 1.0)
	zzt = LoadTrace.zz(zzt, "valley_session.gd sync_music_context:508")
	var ev := md.evaluate_context(merged, delta)
	zzt = LoadTrace.zz(zzt, "valley_session.gd sync_music_context:509")
	return {
		"ok": bool(ev.get("ok", false)),
		"state": md.current_state(),
		"changed": bool(ev.get("changed", false)),
		"suppressed": bool(ev.get("suppressed", false)),
		"threat": merged["threat"],
		"weather_state": weather_sim.weather_state if weather_sim != null else "",
		"listener_slot": md.listener_slot(),
		"eval": ev,
	}


func m9_m11_m13_status(player_slot: int = 0) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	return {
		"theme_id": theme_id,
		"player_needs_mode": String(player_needs_mode),
		"m9_ready": m9_world != null and (player_slot in m9_world.active_slots()),
		"m9_slot_hash": m9_world.slot_hash(player_slot) if m9_world != null else "",
		"m11_ready": livelihoods != null and livelihoods.has_slot(player_slot),
		"m11_slot_digest": livelihoods.slot_digest(player_slot) if (livelihoods != null and livelihoods.has_slot(player_slot)) else "",
		"m13_ready": m13_session != null and (player_slot in m13_session.active_slots()),
		"m13_slot_hash": m13_session.slot_hash(player_slot) if m13_session != null else "",
		"weather_state": weather_sim.weather_state if weather_sim != null else "",
		"weather_override": weather_override_state,
		"post_m14_ready": post_m14 != null and (player_slot in post_m14.active_slots()),
		"music_state": String(music_director.current_state()) if (music_director != null and is_instance_valid(music_director)) else "",
	}


## A surface biome as the journey sees it: the journey's world.climate biome when the realm's rules set one (the
## weather already lives there), else `world_biome` unchanged (lane c-config; the HUD's bind context uses it).
func surface_biome(world_biome: String) -> String:
	var zzt := Time.get_ticks_usec()
	if lands_told or home_land != "":      # Belorgard wears a land of this climate; round it every land has its own weather
		return LandOf.home(self) if world_biome in ["", LandOf.MEADOW] else world_biome
	zzt = LoadTrace.zz(zzt, "valley_session.gd surface_biome:543")
	var climate := _climate_land()
	zzt = LoadTrace.zz(zzt, "valley_session.gd surface_biome:544")
	return climate if climate != "" else world_biome


## The land the realm's rules set for the journey's weather (world.climate), "" when they set none.
func _climate_land() -> String:
	var zzt := Time.get_ticks_usec()
	return _JourneyKnobs.weather_biome(_JourneyKnobs.overrides_of(self))


## The biome the active hamlet lives under: the journey's world.climate when the realm's rules set one (lane
## c-config: one valley, one climate; JourneyKnobs.CLIMATE_WEATHER), else the hamlet's own from the ValleyMap.
func active_hamlet_biome() -> String:
	var zzt := Time.get_ticks_usec()
	if lands_told:
		return LandOf.here(self)
	zzt = LoadTrace.zz(zzt, "valley_session.gd active_hamlet_biome:557")
	if home_land != "":
		return home_land
	zzt = LoadTrace.zz(zzt, "valley_session.gd active_hamlet_biome:559")
	var climate := _climate_land()
	zzt = LoadTrace.zz(zzt, "valley_session.gd active_hamlet_biome:560")
	if climate != "":
		return climate
	zzt = LoadTrace.zz(zzt, "valley_session.gd active_hamlet_biome:562")
	if valley_map != null:
		var h := valley_map.hamlet_by_settlement(active_settlement_id)
		if not h.is_empty():
			var b := String(h.get("biome", "temperate_meadow")).strip_edges().to_lower()
			if b != "":
				return b
	zzt = LoadTrace.zz(zzt, "valley_session.gd active_hamlet_biome:568")
	return "temperate_meadow"


## The land home's fields lie in, wherever he is now.
func home_biome() -> String:
	var zzt := Time.get_ticks_usec()
	if lands_told or home_land != "":
		return LandOf.home(self)
	zzt = LoadTrace.zz(zzt, "valley_session.gd home_biome:575")
	var climate := _climate_land()    # land: ok, a journey from before the lands
	zzt = LoadTrace.zz(zzt, "valley_session.gd home_biome:576")
	if climate != "":
		return climate
	zzt = LoadTrace.zz(zzt, "valley_session.gd home_biome:578")
	var b := String(valley_map.hub_hamlet().get("biome", "")).strip_edges().to_lower() if valley_map != null else ""
	zzt = LoadTrace.zz(zzt, "valley_session.gd home_biome:579")
	return b if b != "" else "temperate_meadow"    # land: ok, a journey from before the lands


## Synchronizes authoritative WeatherClimateSim to the active hamlet biome & Chronicle tick.
## `exact`: the biome named is the land stood on, looked up by the ground itself (a meadow of the country is one).
## Preserves active manual weather override when `preserve_override == true` on surface biomes.
func sync_weather_to_world(biome_override: String = "", tick_override: int = -1, preserve_override: bool = true, exact := false) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var target_biome := biome_override.strip_edges().to_lower()
	zzt = LoadTrace.zz(zzt, "valley_session.gd sync_weather_to_world:587")
	if target_biome == "":
		target_biome = active_hamlet_biome()
	elif not exact and weather_sim != null and not bool(weather_sim.get_biome_meta(target_biome).get("surface_precipitation_blocked", false)):
		# A surface biome (the valley world's own) lives under the journey's climate; underground ones keep theirs.
		target_biome = surface_biome(target_biome)
	zzt = LoadTrace.zz(zzt, "valley_session.gd sync_weather_to_world:592")
	var target_tick := tick_override if tick_override >= 0 else _current_chronicle_tick()
	zzt = LoadTrace.zz(zzt, "valley_session.gd sync_weather_to_world:593")
	if weather_sim == null:
		weather_sim = WeatherClimateSim.new(world_seed, target_biome, target_tick, true)
		var wov := _JourneyKnobs.overrides_of(self)
		if not wov.is_empty() and weather_sim.has_method(&"apply_knobs"):
			weather_sim.call(&"apply_knobs", wov)
	zzt = LoadTrace.zz(zzt, "valley_session.gd sync_weather_to_world:598")
	var bmeta := weather_sim.get_biome_meta(target_biome)
	zzt = LoadTrace.zz(zzt, "valley_session.gd sync_weather_to_world:599")
	if bool(bmeta.get("surface_precipitation_blocked", false)):
		weather_sim.current_tick = maxi(0, target_tick)
		weather_sim._sync_calendar_from_tick()
		weather_sim.set_biome(target_biome, true)
		return weather_sim.get_snapshot()

	zzt = LoadTrace.zz(zzt, "valley_session.gd sync_weather_to_world:605")
	if weather_sim.biome_id != target_biome:
		if not weather_sim.surface_precipitation_blocked and weather_override_state == "" and target_tick > weather_sim.current_tick:
			weather_sim.advance_to_tick(target_tick)     # the days of the way are over when he comes into the other land
		weather_sim.set_biome(target_biome, true)
	zzt = LoadTrace.zz(zzt, "valley_session.gd sync_weather_to_world:609")
	if preserve_override and weather_override_state != "":
		weather_sim.hold_to_tick(target_tick)
		weather_sim.set_weather_override(weather_override_state)
		return weather_sim.get_snapshot()
	zzt = LoadTrace.zz(zzt, "valley_session.gd sync_weather_to_world:613")
	return weather_sim.advance_to_tick(target_tick)


## Switches active weather state (`auto` or any of the 9 canonical WeatherClimateSim states).
func set_weather_mode(mode_raw: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var mode := mode_raw.strip_edges().to_lower()
	zzt = LoadTrace.zz(zzt, "valley_session.gd set_weather_mode:619")
	if weather_sim == null:
		weather_sim = WeatherClimateSim.new(world_seed, active_hamlet_biome(), _current_chronicle_tick(), true)
		var wov2 := _JourneyKnobs.overrides_of(self)
		if not wov2.is_empty() and weather_sim.has_method(&"apply_knobs"):
			weather_sim.call(&"apply_knobs", wov2)
	zzt = LoadTrace.zz(zzt, "valley_session.gd set_weather_mode:624")
	if mode == "auto":
		weather_override_state = ""
		var surf_biome := weather_sim.biome_id if weather_sim.surface_precipitation_blocked else active_hamlet_biome()
		weather_sim.set_biome(surf_biome, true)
		var snap := weather_sim.advance_to_tick(_current_chronicle_tick())
		snap["ok"] = true
		snap["mode"] = "auto"
		return snap
	zzt = LoadTrace.zz(zzt, "valley_session.gd set_weather_mode:632")
	if not (mode in WeatherClimateSim.WEATHER_STATES):
		return {
			"ok": false,
			"error": "unknown weather state '%s' (valid: %s, auto)" % [mode_raw, ", ".join(WeatherClimateSim.WEATHER_STATES)],
		}
	zzt = LoadTrace.zz(zzt, "valley_session.gd set_weather_mode:637")
	var res := weather_sim.set_weather_override(mode)
	zzt = LoadTrace.zz(zzt, "valley_session.gd set_weather_mode:638")
	if bool(res.get("ok", false)):
		weather_override_state = mode
		res["mode"] = "override"
	zzt = LoadTrace.zz(zzt, "valley_session.gd set_weather_mode:641")
	return res


## Ensures PostM14Session is mounted, joined for `player_slot`, and deterministically seeded from live Chronicle.
func ensure_post_m14_seeded(player_slot: int = 0, need_epoch: bool = false) -> PostM14Session:
	var zzt := Time.get_ticks_usec()
	if post_m14 == null:
		post_m14 = PostM14Session.new(world_seed, {
			"notice_feed": notice_feed,
			"law_morph": m9_world.caster_law_morph if m9_world != null else null,
		})
		_post_m14_seeded = false
		_post_m14_epoch_captured = false
	zzt = LoadTrace.zz(zzt, "valley_session.gd ensure_post_m14_seeded:653")
	var eff_pid := int(game_session.slots.person_of(player_slot)) if (game_session != null and game_session.slots.is_active(player_slot)) else ((0x14 << 56) | (player_slot + 1))
	zzt = LoadTrace.zz(zzt, "valley_session.gd ensure_post_m14_seeded:654")
	if not (player_slot in post_m14.active_slots()):
		post_m14.join_player(player_slot, "Slot_%d" % player_slot, {"person_id": eff_pid})
	zzt = LoadTrace.zz(zzt, "valley_session.gd ensure_post_m14_seeded:656")
	var now_t := _current_chronicle_tick()
	zzt = LoadTrace.zz(zzt, "valley_session.gd ensure_post_m14_seeded:657")
	post_m14._sync_tick(maxi(1440, now_t))
	zzt = LoadTrace.zz(zzt, "valley_session.gd ensure_post_m14_seeded:658")
	var ov_m14 := _JourneyKnobs.overrides_of(self)
	zzt = LoadTrace.zz(zzt, "valley_session.gd ensure_post_m14_seeded:659")
	if not ov_m14.is_empty():
		if post_m14.religion != null and post_m14.religion.has_method(&"apply_knobs"):
			post_m14.religion.call(&"apply_knobs", ov_m14)
		if post_m14.mind_magic != null and post_m14.mind_magic.has_method(&"apply_knobs"):
			post_m14.mind_magic.call(&"apply_knobs", ov_m14)
		if post_m14.epoch != null and post_m14.epoch.has_method(&"apply_knobs"):
			post_m14.epoch.call(&"apply_knobs", ov_m14)

	zzt = LoadTrace.zz(zzt, "valley_session.gd ensure_post_m14_seeded:667")
	if not _post_m14_seeded or post_m14.religion.faiths.is_empty():
		var sid := active_settlement_id if active_settlement_id != 0 else 1
		var sname := settlement_name(sid)
		var scult := settlement_culture(sid)
		if chronicle != null:
			post_m14.religion.seed_from_chronicle(chronicle)
		if post_m14.religion.faiths.is_empty():
			var f1 := post_m14.religion.found_faith("Vigil of the Hearth-Flame", scult, {
				"asceticism": -15, "charity": 65, "zeal": 45, "iconoclasm": -50, "afterlife": 55,
			}, {"structure": "monolatry", "settlement_ids": [sid]})
			if bool(f1.get("ok", false)):
				post_m14.religion.generate_creation_myth(int(f1["faith_id"]), chronicle)
		var fkeys := post_m14.religion.faiths.keys()
		fkeys.sort()
		if not fkeys.is_empty():
			var lead_fid := int(fkeys[0])
			if chronicle != null and post_m14.religion.get_myths_for_faith(lead_fid).size() < 2:
				post_m14.religion.ingest_chronicle_legends(chronicle, lead_fid, 3)
			if post_m14.religion.relics.is_empty():
				var f_myths := post_m14.religion.get_myths_for_faith(lead_fid)
				var lead_mid := int((f_myths[0] as Dictionary).get("myth_id", 0)) if not f_myths.is_empty() else 0
				post_m14.religion.enshrine_relic(lead_fid, sid, "Lantern of %s" % sname, 0, lead_mid, 2, -1)

		var local_law := MindMagicSim.culture_mind_law(scult)
		post_m14.mind_magic.set_region_law(sid, local_law)
		post_m14.mind_magic.set_region_law(10, "legal")
		post_m14.mind_magic.set_region_law(20, "licensed")
		post_m14.mind_magic.set_region_law(30, "banned")

		if post_m14.culture_feudal.settlements.is_empty():
			var core_c := scult if post_m14.culture_feudal.culture_specs.has(scult) else "hearthfolk"
			var drift_src := "imperial" if core_c != "imperial" else "hearthfolk"
			post_m14.culture_feudal.register_settlement_culture(sid, sname, core_c)
			post_m14.culture_feudal.step_culture_generation(sid, [
				{"source_culture": drift_src, "kind": "trade_route", "intensity_bp": 4200},
			], -1)
			post_m14.culture_feudal.step_culture_generation(sid, [
				{"source_culture": drift_src, "kind": "trade_route", "intensity_bp": 3600},
			], -1)

		if post_m14.culture_feudal.vassals.is_empty():
			var r_crown := post_m14.culture_feudal.create_feudal_node("High Crown of the Realm", CultureDriftVassalage.TIER_CROWN, 2000, 800, {"title": "Crown"})
			var r_duke := post_m14.culture_feudal.create_feudal_node("Duchy of the Old Marches", CultureDriftVassalage.TIER_DUKE, 1200, 500, {"title": "Duke"})
			var r_baron := post_m14.culture_feudal.create_feudal_node("Barony of %s" % sname, CultureDriftVassalage.TIER_BARON, 600, 260, {"title": "Baron", "settlement_ids": [sid]})
			var r_reeve := post_m14.culture_feudal.create_feudal_node("Reeve of %s Square" % sname, CultureDriftVassalage.TIER_REEVE, 320, 120, {"title": "Reeve", "settlement_ids": [sid]})
			if bool(r_crown.get("ok", false)) and bool(r_duke.get("ok", false)) and bool(r_baron.get("ok", false)) and bool(r_reeve.get("ok", false)):
				var cid_v := int(r_crown["vassal_id"])
				var did_v := int(r_duke["vassal_id"])
				var bid_v := int(r_baron["vassal_id"])
				var rid_v := int(r_reeve["vassal_id"])
				post_m14.culture_feudal.swear_homage(did_v, cid_v, 2000, 2500, -1)
				post_m14.culture_feudal.swear_homage(bid_v, did_v, 2000, 3000, -1)
				post_m14.culture_feudal.swear_homage(rid_v, bid_v, 2500, 2500, -1)
				post_m14.culture_feudal.collect_tax_cascade(cid_v, -1)
		_post_m14_seeded = true

	zzt = LoadTrace.zz(zzt, "valley_session.gd ensure_post_m14_seeded:723")
	if need_epoch and (not _post_m14_epoch_captured or post_m14.epoch.timelines.is_empty()):
		post_m14.epoch.capture_epoch_timeline(world_seed, preset_name, 300, 10, {
			"label": "chronicle_300y",
			"world_size": "tiny",
			"threads": 1,
			"base_religion_count": maxi(2, post_m14.religion.faiths.size()),
		})
		_post_m14_epoch_captured = true
	zzt = LoadTrace.zz(zzt, "valley_session.gd ensure_post_m14_seeded:731")
	return post_m14


func _register_session_subsystems() -> void:
	var zzt := Time.get_ticks_usec()
	game_session.register_subsystem("quest_log", quest_log)
	zzt = LoadTrace.zz(zzt, "valley_session.gd _register_session_subsystems:736")
	game_session.register_subsystem("swim", swim)
	zzt = LoadTrace.zz(zzt, "valley_session.gd _register_session_subsystems:737")
	game_session.register_subsystem("needs", needs)
	zzt = LoadTrace.zz(zzt, "valley_session.gd _register_session_subsystems:738")
	game_session.register_subsystem("quest_director", quest_director)
	zzt = LoadTrace.zz(zzt, "valley_session.gd _register_session_subsystems:739")
	game_session.register_subsystem("valley_state", _valley_adapter)
	zzt = LoadTrace.zz(zzt, "valley_session.gd _register_session_subsystems:740")
	game_session.register_subsystem("valley_surfaces", _econ_adapter)
	zzt = LoadTrace.zz(zzt, "valley_session.gd _register_session_subsystems:741")
	game_session.register_subsystem("item_ledger", _ledger_adapter)
	zzt = LoadTrace.zz(zzt, "valley_session.gd _register_session_subsystems:742")
	game_session.register_subsystem("progression", _progress_adapter)
	zzt = LoadTrace.zz(zzt, "valley_session.gd _register_session_subsystems:743")
	game_session.register_subsystem("valley_player", player_save)
	zzt = LoadTrace.zz(zzt, "valley_session.gd _register_session_subsystems:744")
	ValleyPeopleSave.register(self)  # WS5b: Belorgard's people, the notice board and M5 director, Council and Crime pages
	zzt = LoadTrace.zz(zzt, "valley_session.gd _register_session_subsystems:745")
	ValleyMountSave.register(self)  # prod-mount: the slot's horses (TRVL, valley_mounts)
	zzt = LoadTrace.zz(zzt, "valley_session.gd _register_session_subsystems:746")
	ValleyLandSave.register(self)  # lane N land: tools, the strip's lease, the pen, the places' stocks, the market's glut (ECON, valley_land)
	zzt = LoadTrace.zz(zzt, "valley_session.gd _register_session_subsystems:747")
	ValleyEarthSave.register(self)  # lane DG: the cells of ground hands have changed, and the digger's clods (ECON, valley_earth)
	zzt = LoadTrace.zz(zzt, "valley_session.gd _register_session_subsystems:748")
	ValleyWaterSave.register(self)  # lane N water: boat hire and horse gear (TRVL, n_water)
	zzt = LoadTrace.zz(zzt, "valley_session.gd _register_session_subsystems:749")
	RealmWatch.register(self)  # lane M: the realm watch's levy roll and heralds (NOTB, valley_realm_watch)
	zzt = LoadTrace.zz(zzt, "valley_session.gd _register_session_subsystems:750")
	WarBandSave.register(self)  # P5 war band: the slot's band (TRVL, valley_warband)
	zzt = LoadTrace.zz(zzt, "valley_session.gd _register_session_subsystems:751")
	ValleySiege.register(self)  # a Chronicle siege of the walked town (TRVL, valley_siege)
	zzt = LoadTrace.zz(zzt, "valley_session.gd _register_session_subsystems:752")
	EarthWaysSave.register(self)  # lane DG ways: what became of holes, graves and caches (TRVL, earth_ways)
	zzt = LoadTrace.zz(zzt, "valley_session.gd _register_session_subsystems:753")
	ValleyCourt.register(self)  # W lord play: the town's court (CRIM, valley_court)
	zzt = LoadTrace.zz(zzt, "valley_session.gd _register_session_subsystems:754")
	ValleyRankVerbs.register(self)  # P5: rank verbs in the valley (PLYR, rank_verbs)
	zzt = LoadTrace.zz(zzt, "valley_session.gd _register_session_subsystems:755")
	SkillBook.of(self)  # cloud SK: skill trees (PLYR, skill_book)
	zzt = LoadTrace.zz(zzt, "valley_session.gd _register_session_subsystems:756")
	ValleySkillLessons.register(self)  # B2 skills: the drill-master's paid lessons (PLYR, skill_lessons)
	zzt = LoadTrace.zz(zzt, "valley_session.gd _register_session_subsystems:757")
	ValleyCouncil.register(self)  # B2 cloud X factions: the hall's council, its sittings and effects (PROG, faction_council)
	zzt = LoadTrace.zz(zzt, "valley_session.gd _register_session_subsystems:758")
	ValleyLaw.register(self)  # cloud X B2 law: sentence, held goods, bounties' crimes, fence job (PLYR, valley_law)
	zzt = LoadTrace.zz(zzt, "valley_session.gd _register_session_subsystems:759")
	ValleyManor.register(self)  # P5: the player's estate (ECON, manor)
	zzt = LoadTrace.zz(zzt, "valley_session.gd _register_session_subsystems:760")
	ValleyHomes.register(self)  # B2 property: furnishings, lodger, weekly reckoning of the walked town's houses (PLYR, valley_homes)
	zzt = LoadTrace.zz(zzt, "valley_session.gd _register_session_subsystems:761")
	WildPlacesStore.register(self)  # cloud Y parts 3/4: wild places, nests and hunting grounds (LAIR, wild_places)
	zzt = LoadTrace.zz(zzt, "valley_session.gd _register_session_subsystems:762")
	StationCraft.register_save(self)  # cloud W craft: the town stations' modes, practice and buyers (ECON, valley_craft)
	zzt = LoadTrace.zz(zzt, "valley_session.gd _register_session_subsystems:763")
	RealmLawBook.register(self)  # cloud U laws: the realm's laws last cried, licences and leaves (NOTB, realm_laws)
	zzt = LoadTrace.zz(zzt, "valley_session.gd _register_session_subsystems:764")
	RealmCollectors.register(self)  # lane M: tax collector, bridge toll, refugees in person (NOTB, realm_collectors)
	zzt = LoadTrace.zz(zzt, "valley_session.gd _register_session_subsystems:765")
	EnteringLog.register(self)  # cloud Y: the troubles opened when a slot came into a town (PLYR, entering)
	zzt = LoadTrace.zz(zzt, "valley_session.gd _register_session_subsystems:766")
	VillagesLog.register(self)  # cloud Y: what each slot did in the towns away from home (PLYR, villages)
	zzt = LoadTrace.zz(zzt, "valley_session.gd _register_session_subsystems:767")
	VillainRoll.register(self)  # cloud Y: villains with a life, shared and per-slot grudges (LAIR, villains)
	zzt = LoadTrace.zz(zzt, "valley_session.gd _register_session_subsystems:768")
	GrainCarts.of(self)  # cloud MQ: grain on the carts to other towns, shared (TRVL, grain_loads)
	zzt = LoadTrace.zz(zzt, "valley_session.gd _register_session_subsystems:769")
	TownMatters.register(self)  # cloud MQ: what the town quarrels about, shared (LAIR, matters)
	zzt = LoadTrace.zz(zzt, "valley_session.gd _register_session_subsystems:770")
	StoryEngine.register(self)  # cloud MQ: the great stories, shared marks and per-slot runs (LAIR, stories)
	zzt = LoadTrace.zz(zzt, "valley_session.gd _register_session_subsystems:771")
	ValleyExtendedSave.register(self)  # Wave 6: VOXD, RSCH, KEYF, BUBL/STLH, GATH, LAIR & extended PLYR
	zzt = LoadTrace.zz(zzt, "valley_session.gd _register_session_subsystems:772")
	WildEncounterLog.register(self)  # cloud Y: encounters on the road, per slot (PLYR, wild_encounters)
	zzt = LoadTrace.zz(zzt, "valley_session.gd _register_session_subsystems:773")
	HamletBook.register(self)  # cloud MQ: what is going on in the hamlets of the near country, per slot (PLYR, hamlets)
	zzt = LoadTrace.zz(zzt, "valley_session.gd _register_session_subsystems:774")
	PleaBook.register(self)  # cloud MQ: what people ask of him and how he ended it, per slot (PLYR, pleas)
	zzt = LoadTrace.zz(zzt, "valley_session.gd _register_session_subsystems:775")
	OnwardLog.register(self)  # cloud Y: the threads of days two to four, per slot (PLYR, onward)
	zzt = LoadTrace.zz(zzt, "valley_session.gd _register_session_subsystems:776")
	RoadLifeLog.register(self)  # cloud U: the road's people met, per slot (PLYR, road_life)
	zzt = LoadTrace.zz(zzt, "valley_session.gd _register_session_subsystems:777")
	TownLifeLog.register(self)  # cloud CT: shelves, keepers' friendship and buffs at the towns' businesses, per slot (PLYR, town_life)
	zzt = LoadTrace.zz(zzt, "valley_session.gd _register_session_subsystems:778")
	TownMemory.register(self)  # cloud X: what the country's townspeople remember of him, per slot (PLYR, town_memory)
	zzt = LoadTrace.zz(zzt, "valley_session.gd _register_session_subsystems:779")
	WaysideLog.register(self)  # cloud U: life beside the road and animals seen, per slot (PLYR, wayside)
	zzt = LoadTrace.zz(zzt, "valley_session.gd _register_session_subsystems:780")
	WarCampaignLog.register(self)  # cloud U war: what each slot was told of the realm's war, its march (PLYR, war_campaign)
	zzt = LoadTrace.zz(zzt, "valley_session.gd _register_session_subsystems:781")
	ServiceLog.register(self)  # cloud U enlist: the slot's service in a realm's host (PLYR, war_service)
	zzt = LoadTrace.zz(zzt, "valley_session.gd _register_session_subsystems:782")
	PlotThread.register(self)  # cloud U plot: how far the slot is drawn into the realm's plot (PLYR, plot_thread)
	zzt = LoadTrace.zz(zzt, "valley_session.gd _register_session_subsystems:783")
	RumourBook.register(self); MapKnowledge.register(self)  # cloud U parts 4/5: rumours heard, the map's knowledge (PLYR, rumours / map_knowledge)
	zzt = LoadTrace.zz(zzt, "valley_session.gd _register_session_subsystems:784")
	ChroniclerShelf.of(self)  # cloud MQ G025: who keeps the town's book for each slot, the other side's books bought (PLYR, chroniclers)
	zzt = LoadTrace.zz(zzt, "valley_session.gd _register_session_subsystems:785")
	ValleyNeedsSave.register(self)  # lane N needs: Belorgard's fever (TRVL, valley_needs)
	zzt = LoadTrace.zz(zzt, "valley_session.gd _register_session_subsystems:786")
	ValleyShareSave.register(self)  # lane N share: the slot's loads on the carts (TRVL, valley_share)
	zzt = LoadTrace.zz(zzt, "valley_session.gd _register_session_subsystems:787")
	ValleyWakingSave.register(self)  # lane N waking: the slot's last broken night, and who stands over him (TRVL, valley_waking)
	zzt = LoadTrace.zz(zzt, "valley_session.gd _register_session_subsystems:788")
	ValleySickness.register(self)  # cloud WE: which towns' plague he was told of (TRVL, valley_sickness)
	zzt = LoadTrace.zz(zzt, "valley_session.gd _register_session_subsystems:789")
	ValleyHomesteadSave.register(self)  # lane N home: the slot's plot, plan, site and shop (TRVL, valley_homestead)
	zzt = LoadTrace.zz(zzt, "valley_session.gd _register_session_subsystems:790")
	ValleyWorksSave.register(self)  # lane DG: what each slot has built piece by piece (TRVL, valley_works)
	zzt = LoadTrace.zz(zzt, "valley_session.gd _register_session_subsystems:791")
	ValleyHamletSave.register(self)  # lane DG: the slot's place in the walked valley (TRVL, valley_hamlet)
	zzt = LoadTrace.zz(zzt, "valley_session.gd _register_session_subsystems:792")
	LineMemory.register(self)  # cloud X voice: the lines each slot's player heard today (PLYR, line_memory)


func _current_chronicle_tick() -> int:
	var zzt := Time.get_ticks_usec()
	if chronicle != null and chronicle.has_method(&"get_tick"):
		return int(chronicle.call(&"get_tick"))
	zzt = LoadTrace.zz(zzt, "valley_session.gd _current_chronicle_tick:798")
	return 0


## Takes over the New Journey wizard's live Chronicle (WS1) instead of generating a second world, so the valley's
## settlements, people and history are the ones the player chose from. GameSession then owns it as if create_world
## had made it.
func _adopt_wizard_chronicle(ch: Object, overrides: Dictionary, threads: int) -> void:
	var zzt := Time.get_ticks_usec()
	game_session.chronicle = ch
	zzt = LoadTrace.zz(zzt, "valley_session.gd _adopt_wizard_chronicle:806")
	game_session.bus.chronicle = ch
	zzt = LoadTrace.zz(zzt, "valley_session.gd _adopt_wizard_chronicle:807")
	CultureRegistry.begin(CultureRegistry.plan(overrides))
	zzt = LoadTrace.zz(zzt, "valley_session.gd _adopt_wizard_chronicle:808")
	game_session.world_seed = int(ch.call(&"get_seed")) if ch.has_method(&"get_seed") else world_seed
	zzt = LoadTrace.zz(zzt, "valley_session.gd _adopt_wizard_chronicle:809")
	game_session.preset_name = preset_name
	zzt = LoadTrace.zz(zzt, "valley_session.gd _adopt_wizard_chronicle:810")
	game_session.config_overrides = overrides.duplicate(true)
	zzt = LoadTrace.zz(zzt, "valley_session.gd _adopt_wizard_chronicle:811")
	game_session.ironman = bool(overrides.get("combat.permadeath", false))
	zzt = LoadTrace.zz(zzt, "valley_session.gd _adopt_wizard_chronicle:812")
	game_session._chronicle_ready = true
	zzt = LoadTrace.zz(zzt, "valley_session.gd _adopt_wizard_chronicle:813")
	game_session.world_id = "world-%s" % RealmRng.to_hex64(game_session.world_seed)
	zzt = LoadTrace.zz(zzt, "valley_session.gd _adopt_wizard_chronicle:814")
	game_session.set_threads(threads)


static func _settlement_exists(ch: Object, sid: int) -> bool:
	var zzt := Time.get_ticks_usec()
	if ch == null or sid == 0:
		return false
	zzt = LoadTrace.zz(zzt, "valley_session.gd _settlement_exists:820")
	for s in ch.call(&"get_settlements"):
		if s is Dictionary and int((s as Dictionary)["id"]) == sid:
			return true
	zzt = LoadTrace.zz(zzt, "valley_session.gd _settlement_exists:823")
	return false


## Boots a live integrated Valley session from Chronicle (default old_empire seed 1, jump_in_year 2).
##
## New Journey keys (WS1, all optional): `chronicle` (the wizard's live Chronicle, adopted when its state hash
## matches `chronicle_state_hash`), `settlement_id` (the chosen start settlement), `adopt_person`, `background`
## (the wizard background Dictionary), `opening_start` (true: run the clock to `start_hour` (default 15:00) on the
## OPENING start date and draw the background's personal tie), `history_years` (years to replay when the wizard
## world cannot be adopted), `start_hour_by_clock` (true: run only to minute 0 of the OPENING day and let WS4's
## LivingClock.begin_journey set `start_hour`; the Living Valley sets it).
func boot(opts: Dictionary = {}) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var err := _DataRoot.missing_error()
	zzt = LoadTrace.zz(zzt, "valley_session.gd boot:836")
	if err != "":
		return {"ok": false, "error": err}
	zzt = LoadTrace.zz(zzt, "valley_session.gd boot:838")
	if not ClassDB.class_exists(&"Chronicle"):
		return {"ok": false, "error": "Chronicle GDExtension class is not registered"}

	zzt = LoadTrace.zz(zzt, "valley_session.gd boot:841")
	preset_name = String(opts.get("preset", "old_empire"))
	zzt = LoadTrace.zz(zzt, "valley_session.gd boot:842")
	world_seed = int(opts.get("seed", 1))
	zzt = LoadTrace.zz(zzt, "valley_session.gd boot:843")
	jump_in_year = int(opts.get("jump_in_year", 2))
	zzt = LoadTrace.zz(zzt, "valley_session.gd boot:844")
	var threads := int(opts.get("threads", 4))
	zzt = LoadTrace.zz(zzt, "valley_session.gd boot:845")
	var req_setl := int(opts.get("settlement_id", 0))
	zzt = LoadTrace.zz(zzt, "valley_session.gd boot:846")
	var join_slots: Array = opts.get("player_slots", [0])
	zzt = LoadTrace.zz(zzt, "valley_session.gd boot:847")
	var overrides: Dictionary = opts.get("config_overrides", {}) if opts.get("config_overrides") is Dictionary else {}
	# Lane M live cadence (SIM_CONTRACT §20.9): the one switch is LiveCadence.ENABLED_BY_DEFAULT (or opts.live_cadence).
	# Off: overrides unchanged. On: the staged live-politics knobs join the world overrides (they act only after a join).
	zzt = LoadTrace.zz(zzt, "valley_session.gd boot:850")
	own_rules = _JourneyKnobs.own_rows(preset_name, overrides).duplicate(true)
	zzt = LoadTrace.zz(zzt, "valley_session.gd boot:851")
	pack_preset = PackPresets.to_save(preset_name)
	zzt = LoadTrace.zz(zzt, "valley_session.gd boot:852")
	rules_kept = true
	zzt = LoadTrace.zz(zzt, "valley_session.gd boot:853")
	var sim_overrides := LiveCadence.with_live_knobs(overrides, opts)   # what the Chronicle is told: it knows its preset itself
	zzt = LoadTrace.zz(zzt, "valley_session.gd boot:854")
	overrides = LiveCadence.with_live_knobs(_JourneyKnobs.world_rules(preset_name, overrides), opts)
	zzt = LoadTrace.zz(zzt, "valley_session.gd boot:855")
	var req_theme := String(opts.get("theme_id", overrides.get("theme", theme_id))).strip_edges().to_lower()
	zzt = LoadTrace.zz(zzt, "valley_session.gd boot:856")
	set_theme_id(req_theme)
	zzt = LoadTrace.zz(zzt, "valley_session.gd boot:857")
	var req_needs_v: Variant = opts.get("player_needs", overrides.get("player.needs", ""))
	zzt = LoadTrace.zz(zzt, "valley_session.gd boot:858")
	if String(req_needs_v).strip_edges() != "":
		set_player_needs_mode(StringName(String(req_needs_v).strip_edges().to_lower()))
	else:
		player_needs_mode = NeedsSim.MODE_WET_COLD

	zzt = LoadTrace.zz(zzt, "valley_session.gd boot:863")
	if not quest_data.loaded or _quest_data_theme_id != theme_id:
		if quest_data.load_all():
			_quest_data_theme_id = theme_id

	zzt = LoadTrace.zz(zzt, "valley_session.gd boot:867")
	var wizard_ch: Object = opts.get("chronicle") as Object if opts.get("chronicle") is Object else null
	zzt = LoadTrace.zz(zzt, "valley_session.gd boot:868")
	var wizard_hash := String(opts.get("chronicle_state_hash", ""))
	zzt = LoadTrace.zz(zzt, "valley_session.gd boot:869")
	var adopt_wizard := (
		wizard_ch != null and is_instance_valid(wizard_ch) and wizard_ch.is_class("Chronicle")
		and String(wizard_ch.call(&"state_hash")) != ""
		and (wizard_hash == "" or String(wizard_ch.call(&"state_hash")) == wizard_hash)
	)
	zzt = LoadTrace.zz(zzt, "valley_session.gd boot:874")
	if adopt_wizard and wizard_ch.has_method(&"get_seed"):
		world_seed = int(wizard_ch.call(&"get_seed"))
	# Decided once, here, and then only read: the switch may have moved when the save is opened. A journey begun with the country
	# on stands on its own seed for now, because the country's plan meets the valley's rim by it.
	zzt = LoadTrace.zz(zzt, "valley_session.gd boot:878")
	country_rev = int(opts.get(RegionSwitch.KEY, RegionSwitch.for_new()))
	zzt = LoadTrace.zz(zzt, "valley_session.gd boot:879")
	RegionSwitch.play(country_rev)
	zzt = LoadTrace.zz(zzt, "valley_session.gd boot:880")
	home_land_seed = int(opts.get("home_land_seed", world_seed if _DataRoot.country_on() and ThemeTown.country() else HOME_LAND))
	zzt = LoadTrace.zz(zzt, "valley_session.gd boot:881")
	home_land_rev = int(opts.get("home_land_rev", GROUND_REV))
	zzt = LoadTrace.zz(zzt, "valley_session.gd boot:882")
	var land_word := String(opts.get("home_land", HomeLandT.begin(preset_name, own_rules, overrides, world_seed)))
	zzt = LoadTrace.zz(zzt, "valley_session.gd boot:883")
	lands_told = land_word != "?"          # "?": on the road in a journey from before the word
	zzt = LoadTrace.zz(zzt, "valley_session.gd boot:884")
	home_land = HomeLandT.known(land_word)
	zzt = LoadTrace.zz(zzt, "valley_session.gd boot:885")
	var adopt_person := maxi(0, int(opts.get("adopt_person", 0)))
	zzt = LoadTrace.zz(zzt, "valley_session.gd boot:886")
	var bg_in: Dictionary = (opts.get("background") as Dictionary).duplicate(true) if opts.get("background") is Dictionary else {}

	zzt = LoadTrace.zz(zzt, "valley_session.gd boot:888")
	_rebuild_subsystems(world_seed)
	zzt = LoadTrace.zz(zzt, "valley_session.gd boot:889")
	_JourneyKnobs.apply_climate(weather_sim, overrides)   # world.climate: the valley's weather (c-config)
	zzt = LoadTrace.zz(zzt, "valley_session.gd boot:890")
	if weather_sim != null and not overrides.is_empty() and weather_sim.has_method(&"apply_knobs"):
		weather_sim.call(&"apply_knobs", overrides)
	zzt = LoadTrace.zz(zzt, "valley_session.gd boot:892")
	_rebuild_m9_m11_m13(world_seed)
	zzt = LoadTrace.zz(zzt, "valley_session.gd boot:893")
	surfaces.apply_knobs(overrides)                        # economy.trade_terms
	zzt = LoadTrace.zz(zzt, "valley_session.gd boot:894")
	game_session.theme_id = theme_id
	zzt = LoadTrace.zz(zzt, "valley_session.gd boot:895")
	game_session.set_threads(threads)
	zzt = LoadTrace.zz(zzt, "valley_session.gd boot:896")
	if adopt_wizard:
		_adopt_wizard_chronicle(wizard_ch, overrides, threads)
	else:
		var cw := game_session.create_world(world_seed, preset_name, sim_overrides)
		if not bool(cw.get("ok", false)):
			return {"ok": false, "error": "Chronicle create_world failed: " + String(cw.get("error", ""))}
		game_session.config_overrides = overrides.duplicate(true)
	zzt = LoadTrace.zz(zzt, "valley_session.gd boot:903")
	game_session.theme_id = theme_id
	zzt = LoadTrace.zz(zzt, "valley_session.gd boot:904")
	if not overrides.is_empty():
		if m9_world != null:
			m9_world.apply_knobs(overrides)
		if m9_spell_bridge != null and m9_spell_bridge.has_method(&"apply_knobs"):
			m9_spell_bridge.call(&"apply_knobs", overrides)
		if livelihoods != null and livelihoods.has_method(&"apply_knobs"):
			livelihoods.call(&"apply_knobs", overrides)
		if quest_director != null and quest_director.has_method(&"apply_knobs"):
			quest_director.call(&"apply_knobs", overrides)
		if progression != null and progression.companion_party != null and progression.companion_party.has_method(&"apply_knobs"):
			progression.companion_party.call(&"apply_knobs", overrides)
		if progression != null and progression.faction_ledger != null and progression.faction_ledger.has_method(&"apply_knobs"):
			progression.faction_ledger.call(&"apply_knobs", overrides)
		if audio != null and audio.has_method(&"apply_knobs"):
			audio.call(&"apply_knobs", overrides)
		if post_m14 != null and post_m14.religion != null and post_m14.religion.has_method(&"apply_knobs"):
			post_m14.religion.call(&"apply_knobs", overrides)
		if post_m14 != null and post_m14.epoch != null and post_m14.epoch.has_method(&"apply_knobs"):
			post_m14.epoch.call(&"apply_knobs", overrides)
	zzt = LoadTrace.zz(zzt, "valley_session.gd boot:923")
	_JourneyKnobs.apply_progression(progression, overrides)   # player.skill_rate / perk_pace (c-config)

	zzt = LoadTrace.zz(zzt, "valley_session.gd boot:925")
	chronicle = game_session.chronicle
	zzt = LoadTrace.zz(zzt, "valley_session.gd boot:926")
	var replay_years := int(opts.get("history_years", jump_in_year))
	zzt = LoadTrace.zz(zzt, "valley_session.gd boot:927")
	if not adopt_wizard and replay_years > 0:
		chronicle.call(&"run_years", replay_years)
	zzt = LoadTrace.zz(zzt, "valley_session.gd boot:929")
	if req_setl != 0 and not _settlement_exists(chronicle, req_setl):
		push_warning("ValleySession: start settlement %d is not in this world; using the default hub" % req_setl)
		req_setl = 0

	# Auto-locate settlement if requested for a specific scenario (shortage / threat / default hub).
	zzt = LoadTrace.zz(zzt, "valley_session.gd boot:934")
	var auto_target := String(opts.get("auto_target", ""))
	zzt = LoadTrace.zz(zzt, "valley_session.gd boot:935")
	if req_setl == 0 and auto_target != "":
		req_setl = _pick_target_settlement(auto_target)
	zzt = LoadTrace.zz(zzt, "valley_session.gd boot:937")
	if req_setl == 0:
		var setls: Array = chronicle.call(&"get_settlements")
		req_setl = int((setls[0] as Dictionary)["id"]) if not setls.is_empty() else ((3 << 56) | 1)

	zzt = LoadTrace.zz(zzt, "valley_session.gd boot:941")
	active_settlement_id = req_setl
	zzt = LoadTrace.zz(zzt, "valley_session.gd boot:942")
	if opts.get("country_rows") is Array:                # the numbers the menu planned this journey's country from
		RegionLay.register(self).give_rows(RegionLay.key_of(world_seed, req_setl), opts["country_rows"])
	zzt = LoadTrace.zz(zzt, "valley_session.gd boot:944")
	deeds = ValleyDeeds.new(self)
	zzt = LoadTrace.zz(zzt, "valley_session.gd boot:945")
	quest_board = ValleyQuestBoard.new(self)
	zzt = LoadTrace.zz(zzt, "valley_session.gd boot:946")
	if realm_watch != null:
		realm_watch.reset()  # lane M: a fresh world
		if not overrides.is_empty() and realm_watch.has_method(&"apply_knobs"):
			realm_watch.call(&"apply_knobs", overrides)
	zzt = LoadTrace.zz(zzt, "valley_session.gd boot:950")
	var rcol := RealmCollectors.of(self)
	zzt = LoadTrace.zz(zzt, "valley_session.gd boot:951")
	if rcol != null:
		rcol.reset()  # lane M: a fresh world
	zzt = LoadTrace.zz(zzt, "valley_session.gd boot:953")
	structure_states.clear()
	zzt = LoadTrace.zz(zzt, "valley_session.gd boot:954")
	deed_history.clear()
	zzt = LoadTrace.zz(zzt, "valley_session.gd boot:955")
	slot_locations.clear()
	zzt = LoadTrace.zz(zzt, "valley_session.gd boot:956")
	voxel_hashes.clear()
	zzt = LoadTrace.zz(zzt, "valley_session.gd boot:957")
	last_voxel_state_summary.clear()

	zzt = LoadTrace.zz(zzt, "valley_session.gd boot:959")
	valley_map = _ValleyMap.new()
	zzt = LoadTrace.zz(zzt, "valley_session.gd boot:960")
	valley_map.build_from_chronicle(chronicle, active_settlement_id)
	zzt = LoadTrace.zz(zzt, "valley_session.gd boot:961")
	surfaces.market.settlement_id = StringName(valley_map.hub_hamlet().get("key", "hub_meadow"))
	zzt = LoadTrace.zz(zzt, "valley_session.gd boot:962")
	_wire_live_hooks()

	# b-classes: a New Journey's character creator (SCHEMA.md 5) sets the lead slot's purse; other slots may bring
	# their own in `creator_slots` {"<slot>": creator}.
	zzt = LoadTrace.zz(zzt, "valley_session.gd boot:966")
	var creators := _creators_from_opts(opts, join_slots)
	zzt = LoadTrace.zz(zzt, "valley_session.gd boot:967")
	_start_who.clear()
	zzt = LoadTrace.zz(zzt, "valley_session.gd boot:968")
	for slot_v: Variant in join_slots:
		var lead := int(slot_v) == int(join_slots[0])
		_start_who[int(slot_v)] = {"creator": creators.get(int(slot_v), {}), "background": bg_in if lead else {}}
	zzt = LoadTrace.zz(zzt, "valley_session.gd boot:971")
	for slot_v in join_slots:
		var sl := int(slot_v)
		var coin := int(opts.get("starting_coin", 120))
		if creators.has(sl):
			coin = int(((creators[sl] as Dictionary)["derived"] as Dictionary)["coin_cp"])
		join_slot(sl, active_settlement_id, coin, adopt_person)

	zzt = LoadTrace.zz(zzt, "valley_session.gd boot:978")
	journey = {}
	zzt = LoadTrace.zz(zzt, "valley_session.gd boot:979")
	DelveSettings.stamp_journey(journey, overrides)   # cloud DB: the delve setting kept with the journey (a load has no overrides)
	zzt = LoadTrace.zz(zzt, "valley_session.gd boot:980")
	var opening_start := bool(opts.get("opening_start", false))
	zzt = LoadTrace.zz(zzt, "valley_session.gd boot:981")
	if opening_start:
		# OPENING (slice plan Q4): a new journey starts in the afternoon (`start_hour`, default 15:00), a few days before a
		# core holiday.
		var near_days := int(overrides.get(_JourneyStart.NEAR_HOLIDAY_KNOB, _JourneyStart.DEFAULT_NEAR_HOLIDAY_DAYS))
		var start_h := _JourneyStart.start_hour_from_config(opts)
		var start := _JourneyStart.opening_start(_current_chronicle_tick(), settlement_culture(active_settlement_id), near_days, start_h)
		# `start_hour_by_clock` (the Living Valley sets it): WS1 sets the DATE only, by running to minute 0 of the
		# OPENING day; WS4's LivingClock.begin_journey (ValleyClockHooks.mount) then moves that fresh day to
		# session_config["start_hour"], so exactly one of the two sets the hour. When the OPENING day is today and
		# minute 0 is already past, the clock would leave the Chronicle alone, so the session runs to the hour itself.
		var day_start := int(start["tick"]) - posmod(int(start["tick"]), _JourneyStart.TICKS_PER_DAY)
		var by_clock := bool(opts.get("start_hour_by_clock", false)) and day_start >= _current_chronicle_tick()
		var run_to := day_start if by_clock else int(start["tick"])
		if run_to > _current_chronicle_tick():
			chronicle.call(&"run_to_tick", run_to)
		start["date"] = String(chronicle.call(&"get_date"))
		start["hour_set_by"] = "living_clock" if by_clock else "journey_start"
		journey["start"] = start
		for sl_e: Variant in join_slots:
			WildEncounterLog.of(self).begin_journey(int(sl_e))   # cloud Y: owed the world's own meeting on the road
	elif bool(opts.get("advance_join_day", true)):
		chronicle.call(&"advance_days", 1)

	zzt = LoadTrace.zz(zzt, "valley_session.gd boot:1004")
	if opening_start or not bg_in.is_empty() or adopt_wizard or not creators.is_empty():
		var lead_slot := int(join_slots[0]) if not join_slots.is_empty() else 0
		var lead_pid := 0
		for row_v in chronicle.call(&"players"):
			if row_v is Dictionary and int((row_v as Dictionary).get("slot", -1)) == lead_slot:
				lead_pid = int((row_v as Dictionary).get("person", 0))
		journey["mode"] = String(opts.get("journey_mode", "new_game"))
		journey["adopted_wizard_chronicle"] = adopt_wizard
		journey["wizard_state_hash"] = wizard_hash
		journey["adopt_person"] = adopt_person
		journey["person_id"] = lead_pid
		journey["background"] = _journey_background_record(bg_in)
		if not bg_in.is_empty():
			journey["opening"] = _JourneyStart.resolve_opening_tie(chronicle, active_settlement_id, lead_pid, bg_in)
			journey["background_start"] = JourneyPurse.apply_background_start(self, lead_slot, bg_in)  # inn-purse: coin + kit once
	# P5 creator: the character (appearance, lifepath, discipline, derived effects) is saved with the journey. Its
	# purse and kit already rode `bg_in` (CreatorJourney.background_with_creator) into apply_background_start.
	zzt = LoadTrace.zz(zzt, "valley_session.gd boot:1021")
	if opts.get("creator") is Dictionary and not (opts["creator"] as Dictionary).is_empty():
		journey["creator"] = (opts["creator"] as Dictionary).duplicate(true)
	zzt = LoadTrace.zz(zzt, "valley_session.gd boot:1023")
	if TownDuty.serves(String(bg_in.get("role", ""))) and bool(bg_in.get("takeover", false)):
		journey["service"] = String(bg_in["role"])      # somebody gives him his day's work (TownDuty), from a fresh journey on
	zzt = LoadTrace.zz(zzt, "valley_session.gd boot:1025")
	if opening_start and not bg_in.is_empty():
		journey["kin"] = "due"      # somebody of the past they chose comes on the first evening (TownKin), once, on a fresh journey only
	zzt = LoadTrace.zz(zzt, "valley_session.gd boot:1027")
	WaysDown.begin(journey)                # cloud PR: who asks him down under the hills, from a fresh journey on
	# VISION P2: the way the journey began ({id, road}); ValleyOrientation reads the road.
	zzt = LoadTrace.zz(zzt, "valley_session.gd boot:1029")
	if opts.get("experience") is Dictionary and not (opts["experience"] as Dictionary).is_empty():
		journey["experience"] = (opts["experience"] as Dictionary).duplicate(true)
		journey["experience_goods"] = _give_experience_goods(int(join_slots[0]) if not join_slots.is_empty() else 0, String(journey["experience"].get("id", "")))
		if not (JourneyExperiences.find(String(journey["experience"].get("id", ""))).get("own_business", []) as Array).is_empty():
			journey["experience_business"] = ""      # a shop to be handed over (TownOwn.start_shop), once, on a fresh journey only

	zzt = LoadTrace.zz(zzt, "valley_session.gd boot:1035")
	if weather_sim != null:      # lane N: the season he chose is the season of the day he arrives
		weather_sim.begin_at(int(chronicle.call(&"get_tick")))
	zzt = LoadTrace.zz(zzt, "valley_session.gd boot:1037")
	sync_weather_to_world("", _current_chronicle_tick(), false)
	zzt = LoadTrace.zz(zzt, "valley_session.gd boot:1038")
	if overrides.has("time.start_season"):  # cloud WE: the season he chose holds for the day he begins on, not for the calendar's first
		weather_sim.apply_knobs({"time.start_season": overrides["time.start_season"]})
	zzt = LoadTrace.zz(zzt, "valley_session.gd boot:1040")
	weather_sim.prime_ground()             # cloud WE: a winter start opens on its snow, a wet spring on its mud
	zzt = LoadTrace.zz(zzt, "valley_session.gd boot:1041")
	var req_weather := String(opts.get("weather", "")).strip_edges().to_lower()
	zzt = LoadTrace.zz(zzt, "valley_session.gd boot:1042")
	if req_weather != "" and req_weather != "auto":
		set_weather_mode(req_weather)

	zzt = LoadTrace.zz(zzt, "valley_session.gd boot:1045")
	_apply_boot_creators(creators, int(join_slots[0]) if not join_slots.is_empty() else 0)
	zzt = LoadTrace.zz(zzt, "valley_session.gd boot:1046")
	sync_all()
	zzt = LoadTrace.zz(zzt, "valley_session.gd boot:1047")
	return {
		"ok": true,
		"seed": world_seed,
		"theme_id": theme_id,
		"player_needs_mode": String(player_needs_mode),
		"weather_state": weather_sim.weather_state if weather_sim != null else "clear",
		"year": int(chronicle.call(&"get_year")),
		"tick": int(chronicle.call(&"get_tick")),
		"date": String(chronicle.call(&"get_date")),
		"state_hash": String(chronicle.call(&"state_hash")),
		"active_settlement_id": active_settlement_id,
		"active_settlement_name": settlement_name(active_settlement_id),
		"data_packs_fingerprint": DataPacks.fingerprint(),
		"journey": journey.duplicate(true),
	}


## Audit 1 item 5 (cloud W): the way to begin's `start_goods` (data/config/experiences.json) put in the slot's pack
## once, on a fresh journey (a merchant starts with stock to trade). Returns what was given, {good: qty}.
func _give_experience_goods(slot: int, experience_id: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var given := {}
	zzt = LoadTrace.zz(zzt, "valley_session.gd _give_experience_goods:1068")
	if experience_id == "" or surfaces == null or not surfaces.has_player(slot):
		return given
	zzt = LoadTrace.zz(zzt, "valley_session.gd _give_experience_goods:1070")
	var want: Variant = JourneyExperiences.find(experience_id).get("start_goods", {})
	zzt = LoadTrace.zz(zzt, "valley_session.gd _give_experience_goods:1071")
	if not (want is Dictionary):
		return given
	zzt = LoadTrace.zz(zzt, "valley_session.gd _give_experience_goods:1073")
	for g: Variant in (want as Dictionary):
		var gn := StringName(str(g))
		var n := clampi(int((want as Dictionary)[g]), 0, 99)
		if n > 0 and ValleySurfaces.BASE_PRICES.has(gn):
			surfaces.credit_goods(slot, gn, n)
			given[String(gn)] = n
	zzt = LoadTrace.zz(zzt, "valley_session.gd _give_experience_goods:1079")
	if not given.is_empty() and purse != null:
		purse.adopt(slot)
	zzt = LoadTrace.zz(zzt, "valley_session.gd _give_experience_goods:1081")
	return given


## b-classes: the finalized creators a boot brings, keyed by player slot: `creator` for the first joined slot,
## `creator_slots` {"<slot>": creator} for others. Invalid ones are dropped with a warning (the slot starts plain).
static func _creators_from_opts(opts: Dictionary, join_slots: Array) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var out := {}
	zzt = LoadTrace.zz(zzt, "valley_session.gd _creators_from_opts:1088")
	var raw := {}
	zzt = LoadTrace.zz(zzt, "valley_session.gd _creators_from_opts:1089")
	if opts.get("creator") is Dictionary and not (opts["creator"] as Dictionary).is_empty() and not join_slots.is_empty():
		raw[int(join_slots[0])] = opts["creator"]
	zzt = LoadTrace.zz(zzt, "valley_session.gd _creators_from_opts:1091")
	if opts.get("creator_slots") is Dictionary:
		for k: Variant in (opts["creator_slots"] as Dictionary):
			if String(k).is_valid_int() and (opts["creator_slots"] as Dictionary)[k] is Dictionary:
				raw[int(String(k))] = (opts["creator_slots"] as Dictionary)[k]
	zzt = LoadTrace.zz(zzt, "valley_session.gd _creators_from_opts:1095")
	for sl: int in raw:
		var c := CreatorRules.finalize(raw[sl])
		var errs := CreatorRules.validate(c)
		if errs.is_empty():
			out[sl] = c
		else:
			push_warning("ValleySession: creator for slot %d is invalid: %s" % [sl, "; ".join(errs)])
	zzt = LoadTrace.zz(zzt, "valley_session.gd _creators_from_opts:1102")
	return out


## b-classes: puts each boot creator's effects on its slot (CreatorRules.apply_to_session), lead slot first.
func _apply_boot_creators(creators: Dictionary, lead_slot: int) -> void:
	var zzt := Time.get_ticks_usec()
	if creators.is_empty():
		return
	zzt = LoadTrace.zz(zzt, "valley_session.gd _apply_boot_creators:1109")
	if creators.has(lead_slot):
		journey["creator_slot"] = lead_slot
	zzt = LoadTrace.zz(zzt, "valley_session.gd _apply_boot_creators:1111")
	var order := creators.keys()
	zzt = LoadTrace.zz(zzt, "valley_session.gd _apply_boot_creators:1112")
	order.sort()
	zzt = LoadTrace.zz(zzt, "valley_session.gd _apply_boot_creators:1113")
	for sl: int in order:
		var cres := CreatorRules.apply_to_session(self, sl, creators[sl])
		if not bool(cres.get("ok", false)):
			push_warning("ValleySession: creator for slot %d not applied: %s" % [sl, String(cres.get("error", ""))])


## The part of a wizard background the session keeps (and saves): ids, names, the story, kit and skills.
static func _journey_background_record(bg: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if bg.is_empty():
		return {}
	zzt = LoadTrace.zz(zzt, "valley_session.gd _journey_background_record:1123")
	var out := {}
	zzt = LoadTrace.zz(zzt, "valley_session.gd _journey_background_record:1124")
	for k: String in ["id", "title", "archetype", "character_name", "settlement_id", "settlement_name", "culture",
			"summary", "history_hook", "starting_coin", "starting_gear", "skills", "social_ties", "adopt_person", "signature", "station", "sex"]:
		if bg.has(k):
			var v: Variant = bg[k]
			out[k] = (v as Dictionary).duplicate(true) if v is Dictionary else ((v as Array).duplicate(true) if v is Array else v)
	zzt = LoadTrace.zz(zzt, "valley_session.gd _journey_background_record:1129")
	return out


## The OPENING preset id of this journey's background ("" without one): what the inn's Opening.apply takes.
func opening_preset_id() -> String:
	var zzt := Time.get_ticks_usec()
	var op: Dictionary = journey.get("opening", {}) if journey.get("opening") is Dictionary else {}
	zzt = LoadTrace.zz(zzt, "valley_session.gd opening_preset_id:1135")
	return String(op.get("preset", ""))


func _pick_target_settlement(kind_hint: String) -> int:
	var zzt := Time.get_ticks_usec()
	if chronicle == null:
		return 0
	zzt = LoadTrace.zz(zzt, "valley_session.gd _pick_target_settlement:1141")
	var v: Object = chronicle.call(&"view")
	zzt = LoadTrace.zz(zzt, "valley_session.gd _pick_target_settlement:1142")
	var best_sid := 0
	zzt = LoadTrace.zz(zzt, "valley_session.gd _pick_target_settlement:1143")
	var best_days := -1
	zzt = LoadTrace.zz(zzt, "valley_session.gd _pick_target_settlement:1144")
	for s in v.call(&"get_active_situations", 0):
		if s is Dictionary and String((s as Dictionary).get("kind_token", "")) == kind_hint:
			var dr := int((s as Dictionary).get("days_remaining", 0))
			if dr > best_days:
				best_days = dr
				best_sid = int((s as Dictionary)["place"])
	zzt = LoadTrace.zz(zzt, "valley_session.gd _pick_target_settlement:1150")
	return best_sid


## Joins `player_slot` cleanly across Chronicle, GameSession (PlayerSlots + NoticeFeed),
## ValleySurfaces, PlayerQuestLog, SwimController, and NeedsSim.
func join_slot(player_slot: int, settlement_id: int = 0, starting_coin: int = 120, adopt_person: int = 0) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if chronicle == null or not game_session.is_chronicle_ready():
		return {"ok": false, "error": "Session not booted"}
	zzt = LoadTrace.zz(zzt, "valley_session.gd join_slot:1158")
	if player_slot < 0 or player_slot >= SaveGame.SHARED_SECTION:
		return {"ok": false, "error": "Invalid player_slot %d" % player_slot}
	zzt = LoadTrace.zz(zzt, "valley_session.gd join_slot:1160")
	var sid := settlement_id if settlement_id != 0 else active_settlement_id
	zzt = LoadTrace.zz(zzt, "valley_session.gd join_slot:1161")
	var row: Dictionary = quest_director.ensure_player_joined(chronicle, player_slot, sid, adopt_person)
	zzt = LoadTrace.zz(zzt, "valley_session.gd join_slot:1162")
	var pid := int(row.get("person", row.get("person_id", 0)))
	zzt = LoadTrace.zz(zzt, "valley_session.gd join_slot:1163")
	notice_feed.register_slot(player_slot)
	zzt = LoadTrace.zz(zzt, "valley_session.gd join_slot:1164")
	if not surfaces.has_player(player_slot):
		surfaces.join_player(player_slot, pid if pid != 0 else (1000 + player_slot), starting_coin)
		surfaces.submit(player_slot, &"discover_tile", {tile = Vector2i(0, 0), kind = &"hub_hamlet"})
		surfaces.flush()
	zzt = LoadTrace.zz(zzt, "valley_session.gd join_slot:1168")
	quest_log.ensure_slot(player_slot)
	zzt = LoadTrace.zz(zzt, "valley_session.gd join_slot:1169")
	swim.ensure_slot(player_slot)
	zzt = LoadTrace.zz(zzt, "valley_session.gd join_slot:1170")
	needs.ensure_slot(player_slot)
	zzt = LoadTrace.zz(zzt, "valley_session.gd join_slot:1171")
	var eff_pid := pid if pid != 0 else (1000 + player_slot)
	zzt = LoadTrace.zz(zzt, "valley_session.gd join_slot:1172")
	var now_t := _current_chronicle_tick()
	zzt = LoadTrace.zz(zzt, "valley_session.gd join_slot:1173")
	if m9_world != null and not (player_slot in m9_world.active_slots()):
		m9_world.on_join_slot(player_slot, eff_pid, now_t)
	zzt = LoadTrace.zz(zzt, "valley_session.gd join_slot:1175")
	if livelihoods != null:
		livelihoods.settlement_id = sid
		if not livelihoods.has_slot(player_slot):
			livelihoods.on_join_slot(player_slot, eff_pid, now_t)
	zzt = LoadTrace.zz(zzt, "valley_session.gd join_slot:1179")
	if m13_session != null and not (player_slot in m13_session.active_slots()):
		m13_session.on_join_slot(player_slot, eff_pid, now_t)
	zzt = LoadTrace.zz(zzt, "valley_session.gd join_slot:1181")
	if post_m14 != null and not (player_slot in post_m14.active_slots()):
		post_m14.join_player(player_slot, "Slot_%d" % player_slot, {"person_id": eff_pid})
	zzt = LoadTrace.zz(zzt, "valley_session.gd join_slot:1183")
	_join_progression(player_slot, eff_pid, now_t)
	zzt = LoadTrace.zz(zzt, "valley_session.gd join_slot:1184")
	slot_locations[player_slot] = sid
	zzt = LoadTrace.zz(zzt, "valley_session.gd join_slot:1185")
	return {"ok": pid != 0, "player_slot": player_slot, "person_id": pid, "settlement_id": sid}


## WS7: carries every purse mirror's pending change into ValleySurfaces for every joined slot.
func reconcile_purses() -> void:
	var zzt := Time.get_ticks_usec()
	if purse == null or surfaces == null:
		return
	zzt = LoadTrace.zz(zzt, "valley_session.gd reconcile_purses:1192")
	var ks := surfaces._players.keys()
	zzt = LoadTrace.zz(zzt, "valley_session.gd reconcile_purses:1193")
	ks.sort()
	zzt = LoadTrace.zz(zzt, "valley_session.gd reconcile_purses:1194")
	for k: Variant in ks:
		purse.reconcile(int(k))


## WS7: joins `player_slot` to the valley's ProgressionWorld (bound once to the live Chronicle's factions,
## companions and houses), gives a fresh slot its starting kit, and makes every purse mirror equal the
## ValleySurfaces purse.
func _join_progression(player_slot: int, person_id: int, tick: int) -> void:
	var zzt := Time.get_ticks_usec()
	if progression == null:
		return
	zzt = LoadTrace.zz(zzt, "valley_session.gd _join_progression:1204")
	if not _progression_chronicle_bound and chronicle != null:
		progression.bind_chronicle(chronicle)
		_progression_chronicle_bound = true
	zzt = LoadTrace.zz(zzt, "valley_session.gd _join_progression:1207")
	var fresh := not progression.has_slot(player_slot)
	zzt = LoadTrace.zz(zzt, "valley_session.gd _join_progression:1208")
	if fresh:
		progression.on_join_slot(player_slot, person_id, tick)
		_seat_by_station(player_slot, person_id)
	zzt = LoadTrace.zz(zzt, "valley_session.gd _join_progression:1211")
	var led: ItemLedger = m9_world.item_ledger if m9_world != null else null
	zzt = LoadTrace.zz(zzt, "valley_session.gd _join_progression:1212")
	if led != null and led.is_slot_active(player_slot) and led.list_items(player_slot).is_empty():
		_grant_starting_gear(player_slot, person_id)
	zzt = LoadTrace.zz(zzt, "valley_session.gd _join_progression:1214")
	if purse != null:
		purse.bind(surfaces, led, progression)
		purse.adopt(player_slot)


## A slot that steps into a person of station (Chronicle: the ruler, an heir, a noble or official sworn to the realm)
## is known at the realm's hall from the first hour: the ruler as Councillor, any other officer by birth as Elder
## (FactionLedger.seat_by_station). A guard or a soldier is Sworn. Anyone else starts as an Outsider and earns the ladder.
func _seat_by_station(player_slot: int, person_id: int) -> void:
	var zzt := Time.get_ticks_usec()
	var fl: FactionLedger = progression.faction_ledger if progression != null else null
	zzt = LoadTrace.zz(zzt, "valley_session.gd _seat_by_station:1224")
	if fl == null or chronicle == null or person_id <= 0 or not chronicle.has_method(&"directive_check"):
		return
	zzt = LoadTrace.zz(zzt, "valley_session.gd _seat_by_station:1226")
	var chk: Dictionary = chronicle.call(&"directive_check", person_id, 1, 0)
	zzt = LoadTrace.zz(zzt, "valley_session.gd _seat_by_station:1227")
	var rid := int(chk.get("faction", 0))
	zzt = LoadTrace.zz(zzt, "valley_session.gd _seat_by_station:1228")
	if rid == 0:
		return
	zzt = LoadTrace.zz(zzt, "valley_session.gd _seat_by_station:1230")
	if not bool(chk.get("station", false)):
		# QA 2026-12-23: one who takes up the life of a guard has sworn already; a trader or a farmer of the place has not.
		var who: Dictionary = _start_who.get(player_slot, {})
		if StartGear.kind_of(who.get("creator", {}), who.get("background", {})) != "takeover" or not (_role_of(person_id) in ["guard", "soldier"]):
			return
		for r_v: Variant in chronicle.call(&"get_realms"):
			if int((r_v as Dictionary).get("id", 0)) == rid:
				fl.seat_by_station(player_slot, "chron_realm_%d" % int((r_v as Dictionary).get("serial", rid & 0xFFFF)), 2)
		return
	zzt = LoadTrace.zz(zzt, "valley_session.gd _seat_by_station:1239")
	for r_v: Variant in chronicle.call(&"get_realms"):
		var r: Dictionary = r_v
		if int(r.get("id", 0)) == rid:
			var ruler := int(r.get("leader", 0)) == person_id
			fl.seat_by_station(player_slot, "chron_realm_%d" % int(r.get("serial", rid & 0xFFFF)), 5 if ruler else 4)
			return


## Items lane: a fresh slot owns what the person it steps into owns, and nothing else (StartGear): by discipline, ready-made
## character, the taken-over person's role and standing, or the made-up life's own list. No default weapon.
var _start_who := {}                  # player_slot -> {creator, background}, set by boot before the slots join


func _grant_starting_gear(player_slot: int, person_id: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if not ThemeTown.runs("start_gear"):
		return {"ok": true, "kind": "none", "items": []}    # B5: this theme's newcomer carries its goods, not the default kit
	zzt = LoadTrace.zz(zzt, "valley_session.gd _grant_starting_gear:1255")
	var who: Dictionary = (_start_who.get(player_slot, {}) as Dictionary).duplicate()
	zzt = LoadTrace.zz(zzt, "valley_session.gd _grant_starting_gear:1256")
	who["person"] = person_id
	zzt = LoadTrace.zz(zzt, "valley_session.gd _grant_starting_gear:1257")
	who["seed"] = world_seed
	zzt = LoadTrace.zz(zzt, "valley_session.gd _grant_starting_gear:1258")
	who["biome"] = active_hamlet_biome()
	zzt = LoadTrace.zz(zzt, "valley_session.gd _grant_starting_gear:1259")
	who["culture"] = settlement_culture(active_settlement_id)
	zzt = LoadTrace.zz(zzt, "valley_session.gd _grant_starting_gear:1260")
	who["role"] = _role_of(person_id)
	zzt = LoadTrace.zz(zzt, "valley_session.gd _grant_starting_gear:1261")
	var plan := StartGear.plan(who)
	zzt = LoadTrace.zz(zzt, "valley_session.gd _grant_starting_gear:1262")
	var kind := StartGear.kind_of(who.get("creator", {}), who.get("background", {}))
	zzt = LoadTrace.zz(zzt, "valley_session.gd _grant_starting_gear:1263")
	var wealth := StartGear.wealth_of(String(who["role"])) if kind == "takeover" else "middling"
	zzt = LoadTrace.zz(zzt, "valley_session.gd _grant_starting_gear:1264")
	var ctx := GearMaker.context(self, person_id, wealth)
	zzt = LoadTrace.zz(zzt, "valley_session.gd _grant_starting_gear:1265")
	if kind == "creator":
		ctx["spells"] = (((who["creator"] as Dictionary).get("derived", {}) as Dictionary).get("spells", []) as Array).duplicate()
	zzt = LoadTrace.zz(zzt, "valley_session.gd _grant_starting_gear:1267")
	var res := StartGear.grant(self, player_slot, plan, ctx)
	zzt = LoadTrace.zz(zzt, "valley_session.gd _grant_starting_gear:1268")
	res["kind"] = kind
	zzt = LoadTrace.zz(zzt, "valley_session.gd _grant_starting_gear:1269")
	return res


func _role_of(person_id: int) -> String:
	var zzt := Time.get_ticks_usec()
	if chronicle != null and person_id != 0:
		for n: Variant in chronicle.call(&"get_notables", 0):
			if n is Dictionary and int((n as Dictionary).get("id", 0)) == person_id:
				return String((n as Dictionary).get("role", ""))
	zzt = LoadTrace.zz(zzt, "valley_session.gd _role_of:1277")
	return ""


## WS7: builds the Council's counting houses (M8Session seeded from the Chronicle) and the Crime page's
## session on first use, and joins `player_slot` to both. They are not saved with the valley yet (README).
func ensure_hub_models(player_slot: int, display_name: String = "Wayfarer") -> void:
	var zzt := Time.get_ticks_usec()
	if chronicle == null:
		return
	zzt = LoadTrace.zz(zzt, "valley_session.gd ensure_hub_models:1285")
	var home := int(slot_locations.get(player_slot, active_settlement_id))
	zzt = LoadTrace.zz(zzt, "valley_session.gd ensure_hub_models:1286")
	if hub_m8 == null:
		hub_m8 = M8Session.new(world_seed)
		hub_m8.seed_from_chronicle(chronicle, 8)
		var m8_ov := _JourneyKnobs.overrides_of(self)
		if not m8_ov.is_empty() and hub_m8.civic != null and hub_m8.civic.has_method(&"apply_knobs"):
			hub_m8.civic.call(&"apply_knobs", m8_ov)
		ValleyPeopleSave.apply_hub(self)  # WS5b: a loaded journey's counting houses
	zzt = LoadTrace.zz(zzt, "valley_session.gd ensure_hub_models:1293")
	if hub_m8 != null and not hub_m8.travel.slots.has(player_slot):
		var setl_ids: Array = hub_m8.world.settlements.keys()
		setl_ids.sort()
		var m8_home := home if hub_m8.world.settlements.has(home) else (int(setl_ids[0]) if not setl_ids.is_empty() else home)
		hub_m8.join_slot(player_slot, display_name, m8_home, maxi(0, purse.coin(player_slot)) if purse != null else 120)
	zzt = LoadTrace.zz(zzt, "valley_session.gd ensure_hub_models:1298")
	if hub_cc == null:
		hub_cc = CcSession.new(CcData.new(), world_seed)
		hub_cc.attach_notice_feed(notice_feed)
		hub_cc.bind_chronicle(chronicle)
		ValleyPeopleSave.apply_hub(self)  # WS5b: a loaded journey's Crime page
	zzt = LoadTrace.zz(zzt, "valley_session.gd ensure_hub_models:1303")
	if hub_cc != null and hub_cc.underworld != null and m9_world != null:
		hub_cc.underworld.item_ledger = m9_world.item_ledger   # cloud W: a slot's goods live in the one inventory
	zzt = LoadTrace.zz(zzt, "valley_session.gd ensure_hub_models:1305")
	if hub_cc != null and not hub_cc.is_slot_active(player_slot):
		var pid := int(game_session.slots.person_of(player_slot)) if game_session.slots.is_active(player_slot) else (1000 + player_slot)
		hub_cc.join_slot(player_slot, display_name, maxi(0, purse.coin(player_slot)) if purse != null else 120,
			settlement_culture(active_settlement_id), pid)
	zzt = LoadTrace.zz(zzt, "valley_session.gd ensure_hub_models:1309")
	_ensure_hub_politics(player_slot, display_name, home)
	zzt = LoadTrace.zz(zzt, "valley_session.gd ensure_hub_models:1310")
	if m13_session != null:
		if hub_notables != null:
			m13_session.bind_notables(hub_notables, hub_political)
		if hub_m8 != null and hub_m8.travel != null:
			m13_session.bind_travel(hub_m8.travel)
	zzt = LoadTrace.zz(zzt, "valley_session.gd ensure_hub_models:1315")
	_sync_purse_mirrors()
	zzt = LoadTrace.zz(zzt, "valley_session.gd ensure_hub_models:1316")
	if purse != null and surfaces != null and surfaces.has_player(player_slot):
		purse.reconcile(player_slot)


## Pure-headless WarBand binder (P5 personal-scale RTS, <= 20 retainers + companions): ensures `WarBandSave.band_of(self)`
## is wired to live config overrides (`player.warband_cap`), rank cap (`ValleyRankVerbs`), one purse (`ValleyPurse`),
## and recruited companions (`CompanionParty`) without requiring any 3D Node.
func ensure_war_band(player_slot: int = 0) -> WarBand:
	var zzt := Time.get_ticks_usec()
	var band := WarBandSave.band_of(self)
	zzt = LoadTrace.zz(zzt, "valley_session.gd ensure_war_band:1325")
	if band == null:
		return null
	zzt = LoadTrace.zz(zzt, "valley_session.gd ensure_war_band:1327")
	if not band.max_size_fn.is_valid():
		band.max_size_fn = func() -> int:
			var ov := _JourneyKnobs.overrides_of(self)
			if ov.has(WarBand.KNOB):
				return clampi(int(ov[WarBand.KNOB]), 0, WarBand.HARD_CAP)
			return WarBand.data_max_size()
	zzt = LoadTrace.zz(zzt, "valley_session.gd ensure_war_band:1333")
	if not band.slot_cap_fn.is_valid():
		band.slot_cap_fn = func(s: int) -> int:
			var rv := ValleyRankVerbs.of(self)
			return rv.max_band_size(s) if rv != null else WarBand.HARD_CAP
	zzt = LoadTrace.zz(zzt, "valley_session.gd ensure_war_band:1337")
	if not band.purse_coin_fn.is_valid():
		band.purse_coin_fn = func(s: int) -> int:
			return purse.coin(s) if purse != null else (surfaces.coin_of(s) if surfaces != null else 0)
	zzt = LoadTrace.zz(zzt, "valley_session.gd ensure_war_band:1340")
	if not band.purse_debit_fn.is_valid():
		band.purse_debit_fn = func(s: int, cp: int) -> bool:
			if cp <= 0:
				return true
			var have := purse.coin(s) if purse != null else (surfaces.coin_of(s) if surfaces != null else 0)
			if have < cp:
				return false
			if surfaces != null and surfaces.has_player(s):
				surfaces.credit_coin(s, -cp)
			if purse != null:
				purse.reconcile(s)
			return true
	zzt = LoadTrace.zz(zzt, "valley_session.gd ensure_war_band:1352")
	if not band.companions_fn.is_valid():
		band.companions_fn = func(s: int) -> Array:
			if progression != null and progression.companion_party != null:
				return progression.companion_party.get_party(s)
			return []
	zzt = LoadTrace.zz(zzt, "valley_session.gd ensure_war_band:1357")
	if player_slot >= 0 and player_slot < SaveGame.SHARED_SECTION:
		band.ensure_slot(player_slot)
	zzt = LoadTrace.zz(zzt, "valley_session.gd ensure_war_band:1359")
	return band


## Returns true if `player_slot` owns at least one mount in `ValleyMountSave` or `hub_m8.travel` (obeying `travel.mounts`).
func slot_has_mount(player_slot: int) -> bool:
	var zzt := Time.get_ticks_usec()
	var ov := _JourneyKnobs.overrides_of(self)
	zzt = LoadTrace.zz(zzt, "valley_session.gd slot_has_mount:1365")
	if ov.has("travel.mounts") and not bool(ov["travel.mounts"]):
		return false
	zzt = LoadTrace.zz(zzt, "valley_session.gd slot_has_mount:1367")
	var gs_v: Variant = game_session
	zzt = LoadTrace.zz(zzt, "valley_session.gd slot_has_mount:1368")
	if gs_v != null and gs_v.has_method(&"get_subsystem"):
		var mad: Variant = gs_v.call(&"get_subsystem", "valley_mounts")
		if mad != null and mad.has_method(&"to_dict"):
			var rec: Dictionary = mad.call(&"to_dict", player_slot)
			var gone := String(((rec.get("goods", {}) as Dictionary).get("theft", {}) as Dictionary).get("horse", ""))
			for h: Variant in (rec.get("horses", []) as Array):
				if not (h is Dictionary) or gone == "" or String((h as Dictionary).get("id", "")) != gone:       # cloud WE: a stolen one carries nobody
					return true
	zzt = LoadTrace.zz(zzt, "valley_session.gd slot_has_mount:1376")
	if hub_m8 != null and hub_m8.travel != null and hub_m8.travel.slots.has(player_slot):
		var ts: Dictionary = hub_m8.travel.slots[player_slot]
		if int(ts.get("mounted_id", 0)) > 0 or not (ts.get("mounts", []) as Array).is_empty():
			return true
	zzt = LoadTrace.zz(zzt, "valley_session.gd slot_has_mount:1380")
	return false


func _settlement_record_by_id(sid: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if chronicle != null and chronicle.has_method(&"get_settlements"):
		for s_v: Variant in chronicle.call(&"get_settlements"):
			if s_v is Dictionary and int((s_v as Dictionary).get("id", 0)) == sid:
				return s_v as Dictionary
	zzt = LoadTrace.zz(zzt, "valley_session.gd _settlement_record_by_id:1388")
	var h := valley_map.hamlet_by_settlement(sid)
	zzt = LoadTrace.zz(zzt, "valley_session.gd _settlement_record_by_id:1389")
	if not h.is_empty():
		var pos_v: Variant = h.get("pos_m", Vector2.ZERO)
		var pos: Vector2 = pos_v if pos_v is Vector2 else Vector2.ZERO
		return {"id": sid, "name": String(h.get("name", "")), "x": pos.x, "z": pos.y}
	zzt = LoadTrace.zz(zzt, "valley_session.gd _settlement_record_by_id:1393")
	return {}


## Pure deterministic route forecast between `player_slot`'s current settlement and `to_settlement_id`.
## `by`: "road", "guide" (a hired man over a shut pass) or "ferry" (no mud and no snow on the water).
func plan_settlement_travel(player_slot: int, to_settlement_id: int, gait: String = "trot", by: String = "road") -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if chronicle == null or not game_session.is_chronicle_ready():
		return {"ok": false, "error": "Session not booted"}
	zzt = LoadTrace.zz(zzt, "valley_session.gd plan_settlement_travel:1401")
	var from_id := int(slot_locations.get(player_slot, active_settlement_id))
	zzt = LoadTrace.zz(zzt, "valley_session.gd plan_settlement_travel:1402")
	if to_settlement_id <= 0:
		return {"ok": false, "error": "invalid destination settlement"}
	zzt = LoadTrace.zz(zzt, "valley_session.gd plan_settlement_travel:1404")
	if from_id == to_settlement_id:
		return {"ok": false, "error": "already at destination settlement"}
	zzt = LoadTrace.zz(zzt, "valley_session.gd plan_settlement_travel:1406")
	var from_rec := _settlement_record_by_id(from_id)
	zzt = LoadTrace.zz(zzt, "valley_session.gd plan_settlement_travel:1407")
	var to_rec := _settlement_record_by_id(to_settlement_id)
	zzt = LoadTrace.zz(zzt, "valley_session.gd plan_settlement_travel:1408")
	if to_rec.is_empty():
		return {"ok": false, "error": "unknown destination settlement %d" % to_settlement_id}
	zzt = LoadTrace.zz(zzt, "valley_session.gd plan_settlement_travel:1410")
	var dist_km := _road_km(from_id, to_settlement_id)
	# Cloud WE: the weather on the way. A shut pass sends him round, or nowhere without a guide (ValleyWeRoads.way).
	zzt = LoadTrace.zz(zzt, "valley_session.gd plan_settlement_travel:1412")
	var way: Dictionary = {"state": &"open", "round": 0, "km": dist_km} if by == "ferry" else ValleyWeRoads.way(self, from_id, to_settlement_id, _road_km)
	zzt = LoadTrace.zz(zzt, "valley_session.gd plan_settlement_travel:1413")
	var guided: bool = by == "guide" and way["state"] == &"shut"
	zzt = LoadTrace.zz(zzt, "valley_session.gd plan_settlement_travel:1414")
	if way["state"] == &"shut" and not guided:
		var shut_why := ValleyRoadTravel.word("pass_shut", {"to": settlement_name(to_settlement_id)})
		return {"ok": false, "error": shut_why, "why": shut_why, "pass": "shut", "distance_km": dist_km,
			"from_id": from_id, "to_id": to_settlement_id}
	zzt = LoadTrace.zz(zzt, "valley_session.gd plan_settlement_travel:1418")
	dist_km = snappedf(float(way["km"]), 0.1)
	zzt = LoadTrace.zz(zzt, "valley_session.gd plan_settlement_travel:1419")
	var norm_gait := gait.strip_edges().to_lower()
	zzt = LoadTrace.zz(zzt, "valley_session.gd plan_settlement_travel:1420")
	if not (norm_gait in ["walk", "trot", "gallop"]):
		norm_gait = "trot"
	zzt = LoadTrace.zz(zzt, "valley_session.gd plan_settlement_travel:1422")
	var mounted := slot_has_mount(player_slot)
	zzt = LoadTrace.zz(zzt, "valley_session.gd plan_settlement_travel:1423")
	var gait_mult := 1.0 if norm_gait == "walk" else (1.18 if norm_gait == "trot" else 1.40)
	zzt = LoadTrace.zz(zzt, "valley_session.gd plan_settlement_travel:1424")
	var speed_kph := (4.8 if not mounted else 9.6) * gait_mult
	zzt = LoadTrace.zz(zzt, "valley_session.gd plan_settlement_travel:1425")
	var dry_hours := maxf(1.0, snappedf(dist_km / speed_kph, 0.5))
	zzt = LoadTrace.zz(zzt, "valley_session.gd plan_settlement_travel:1426")
	if _ways_known(from_id, to_settlement_id):      # cloud W: over the country's own ground the post takes the hours a ride takes
		dry_hours = RoadWays.hours(dist_km * 1000.0, mounted, gait_mult / 1.18, float(_JourneyKnobs.overrides_of(self).get("time.day_length_min", AtmosphereRig.DEFAULT_DAY_LENGTH_MIN)))
	zzt = LoadTrace.zz(zzt, "valley_session.gd plan_settlement_travel:1428")
	var pr: Dictionary = WeatherActs.rules().get("pass", {})
	zzt = LoadTrace.zz(zzt, "valley_session.gd plan_settlement_travel:1429")
	var rider := WeatherActs.MOUNT if mounted else WeatherActs.FOOT
	zzt = LoadTrace.zz(zzt, "valley_session.gd plan_settlement_travel:1430")
	var ground := 1.0 if by == "ferry" else WeatherActs.pace(self, rider)
	zzt = LoadTrace.zz(zzt, "valley_session.gd plan_settlement_travel:1431")
	if way["state"] == &"hard":
		ground *= float(pr.get("hard_pace", 0.75))
	elif guided:
		ground *= float(pr.get("guide_pace", 0.5))
	zzt = LoadTrace.zz(zzt, "valley_session.gd plan_settlement_travel:1435")
	var hours := maxf(minf(1.0, dry_hours), snappedf(dry_hours / maxf(ground, 0.1), 0.5))
	zzt = LoadTrace.zz(zzt, "valley_session.gd plan_settlement_travel:1436")
	var days := clampi(int(ceil(hours / 10.0)), 1, 30)
	zzt = LoadTrace.zz(zzt, "valley_session.gd plan_settlement_travel:1437")
	var ov := _JourneyKnobs.overrides_of(self)
	zzt = LoadTrace.zz(zzt, "valley_session.gd plan_settlement_travel:1438")
	var ft_mode := String(ov.get("travel.fast_travel", "roads")).strip_edges().to_lower()
	zzt = LoadTrace.zz(zzt, "valley_session.gd plan_settlement_travel:1439")
	if ft_mode == "off":
		return {"ok": false, "error": "fast_travel_disabled", "fast_travel_mode": "off"}
	zzt = LoadTrace.zz(zzt, "valley_session.gd plan_settlement_travel:1441")
	var comp := clampf(float(ov.get("time.travel_compression", 180.0)), 1.0, 1000.0)
	zzt = LoadTrace.zz(zzt, "valley_session.gd plan_settlement_travel:1442")
	var real_seconds := snappedf((hours * 3600.0) / comp, 0.1)
	zzt = LoadTrace.zz(zzt, "valley_session.gd plan_settlement_travel:1443")
	var rate := clampf(float(ov.get("travel.encounter_rate", 1.0)), 0.0, 3.0)
	zzt = LoadTrace.zz(zzt, "valley_session.gd plan_settlement_travel:1444")
	var danger := 0.18
	zzt = LoadTrace.zz(zzt, "valley_session.gd plan_settlement_travel:1445")
	if bool(to_rec.get("besieged", false)) or bool(to_rec.get("ruined", false)):
		danger += 0.25
	zzt = LoadTrace.zz(zzt, "valley_session.gd plan_settlement_travel:1447")
	if bool(to_rec.get("famine", false)):
		danger += 0.12
	zzt = LoadTrace.zz(zzt, "valley_session.gd plan_settlement_travel:1449")
	if float(to_rec.get("unrest", 0.0)) > 0.5:
		danger += 0.10
	# Cloud W (AUDIT_2 #3): goods carried for sale draw eyes on the road. Their worth at the stalls here adds to the
	# danger (data/travel/road_travel_live.json cargo_risk), and the waystone's line says so.
	zzt = LoadTrace.zz(zzt, "valley_session.gd plan_settlement_travel:1453")
	var cargo_cp := ValleyRoadTravel.cargo_worth(self, player_slot)
	zzt = LoadTrace.zz(zzt, "valley_session.gd plan_settlement_travel:1454")
	var cr := ValleyRoadTravel.cfg("cargo_risk")
	zzt = LoadTrace.zz(zzt, "valley_session.gd plan_settlement_travel:1455")
	var cargo_add := 0.0
	zzt = LoadTrace.zz(zzt, "valley_session.gd plan_settlement_travel:1456")
	if cargo_cp > 0 and int(cr.get("per_cp", 0)) > 0:
		cargo_add = minf(float(cr.get("max", 0.25)), float(cargo_cp) / float(cr["per_cp"]) * float(cr.get("add", 0.05)))
	zzt = LoadTrace.zz(zzt, "valley_session.gd plan_settlement_travel:1458")
	danger += cargo_add
	zzt = LoadTrace.zz(zzt, "valley_session.gd plan_settlement_travel:1459")
	if way["state"] == &"hard":
		danger += float(pr.get("hard_danger", 0.06))
	elif guided:
		danger += float(pr.get("guide_danger", 0.1))
	zzt = LoadTrace.zz(zzt, "valley_session.gd plan_settlement_travel:1463")
	var enc_chance := clampf(danger * rate * clampf(float(days) * 0.5, 0.5, 2.0), 0.0, 0.90)
	zzt = LoadTrace.zz(zzt, "valley_session.gd plan_settlement_travel:1464")
	return {
		"cargo_cp": cargo_cp,
		"cargo_danger": snappedf(cargo_add, 0.01),
		"dry_hours": dry_hours,
		"ground": snappedf(ground, 0.01),
		"slow_why": "" if hours <= dry_hours and int(way["round"]) == 0 else ValleyRoadTravel.slow_words(self, way, hours, dry_hours, rider),
		"pass": "guide" if guided else String(way["state"]),
		"round_id": int(way["round"]),
		"ok": true,
		"from_id": from_id,
		"to_id": to_settlement_id,
		"from_name": settlement_name(from_id),
		"to_name": settlement_name(to_settlement_id),
		"distance_km": dist_km,
		"travel_hours": hours,
		"travel_days": days,
		"travel_compression": comp,
		"real_seconds": real_seconds,
		"mounted": mounted,
		"gait": norm_gait,
		"fast_travel_mode": ft_mode,
		"danger": snappedf(danger, 0.01),
		"encounter_chance": snappedf(enc_chance, 0.01),
	}


## Whether both are towns of the open country, whose ways are measured on the ground (ValleyMap.ways_m).
func _ways_known(a: int, b: int) -> bool:
	var zzt := Time.get_ticks_usec()
	return valley_map != null and not RoadWays.planted_blind and (valley_map.ways_m.get(a, {}) as Dictionary).has(b)


## The kilometres between two towns: by the country's own roads where both lie in it, else as the crow flies over the Chronicle's map.
func _road_km(a: int, b: int) -> float:
	var zzt := Time.get_ticks_usec()
	if _ways_known(a, b):
		return maxf(0.1, snappedf(float(valley_map.ways_m[a][b]) / 1000.0, 0.1))
	zzt = LoadTrace.zz(zzt, "valley_session.gd _road_km:1499")
	var ra := _settlement_record_by_id(a)
	zzt = LoadTrace.zz(zzt, "valley_session.gd _road_km:1500")
	var rb := _settlement_record_by_id(b)
	zzt = LoadTrace.zz(zzt, "valley_session.gd _road_km:1501")
	var raw_m := Vector2(float(rb.get("x", 0.0)) - float(ra.get("x", 0.0)), float(rb.get("z", 0.0)) - float(ra.get("z", 0.0))).length()
	zzt = LoadTrace.zz(zzt, "valley_session.gd _road_km:1502")
	return maxf(0.5, snappedf(raw_m / 1000.0 if raw_m > 10.0 else 1.8, 0.1))


## Executes deterministic multi-settlement fast travel with Chronicle time compression, road encounter roll
## (STREAM_TRV_ENCOUNTER obeying `travel.encounter_rate`), market sync, journal entry & News-on-Arrival digest.
func travel_to_settlement(player_slot: int, to_settlement_id: int, opts: Dictionary = {}) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var gait := String(opts.get("gait", "trot"))
	zzt = LoadTrace.zz(zzt, "valley_session.gd travel_to_settlement:1509")
	var plan := plan_settlement_travel(player_slot, to_settlement_id, gait, String(opts.get("mode", "road")))
	zzt = LoadTrace.zz(zzt, "valley_session.gd travel_to_settlement:1510")
	if not bool(plan.get("ok", false)):
		return plan
	zzt = LoadTrace.zz(zzt, "valley_session.gd travel_to_settlement:1512")
	var days := int(plan["travel_days"])
	zzt = LoadTrace.zz(zzt, "valley_session.gd travel_to_settlement:1513")
	var advance := bool(opts.get("advance_chronicle", true))
	zzt = LoadTrace.zz(zzt, "valley_session.gd travel_to_settlement:1514")
	if advance and chronicle != null and chronicle.has_method(&"advance_days"):
		chronicle.call(&"advance_days", days)
	zzt = LoadTrace.zz(zzt, "valley_session.gd travel_to_settlement:1516")
	var now_tick := _current_chronicle_tick()
	zzt = LoadTrace.zz(zzt, "valley_session.gd travel_to_settlement:1517")
	var ent_id := to_settlement_id ^ (player_slot * 4099)
	zzt = LoadTrace.zz(zzt, "valley_session.gd travel_to_settlement:1518")
	var roll := RealmRng.draw_f01(world_seed, ent_id, RealmRng.STREAM_TRV_ENCOUNTER, now_tick, 1)
	zzt = LoadTrace.zz(zzt, "valley_session.gd travel_to_settlement:1519")
	var encounter_kind := "none"
	zzt = LoadTrace.zz(zzt, "valley_session.gd travel_to_settlement:1520")
	var encounter_text := ""
	zzt = LoadTrace.zz(zzt, "valley_session.gd travel_to_settlement:1521")
	var by_water := String(opts.get("mode", "road")) == "ferry"   # W travel: the ferry crossing meets no road
	zzt = LoadTrace.zz(zzt, "valley_session.gd travel_to_settlement:1522")
	if not by_water and float(plan["encounter_chance"]) > 0.0 and roll < float(plan["encounter_chance"]):
		# Cloud Y: who is met is the wild director's draw from the live world (war, famine, lairs, season, the
		# slot's deeds), on the same roll stream and key; "none" when nothing in this world fits the road.
		var wild := WildEncounters.travel_encounter(self, player_slot, ent_id, now_tick)
		if String(wild.get("kind", "")) != "":
			encounter_kind = String(wild["kind"])
			encounter_text = String(wild.get("text", ""))
	zzt = LoadTrace.zz(zzt, "valley_session.gd travel_to_settlement:1529")
	slot_locations[player_slot] = to_settlement_id
	zzt = LoadTrace.zz(zzt, "valley_session.gd travel_to_settlement:1530")
	if player_slot == 0:
		active_settlement_id = to_settlement_id
	zzt = LoadTrace.zz(zzt, "valley_session.gd travel_to_settlement:1532")
	if advance:
		sync_all()
		sync_weather_to_world("", now_tick, true)
		advance_world_days(days)
	zzt = LoadTrace.zz(zzt, "valley_session.gd travel_to_settlement:1536")
	if telemetry != null and telemetry.enabled:
		telemetry.record_travel(player_slot, now_tick * 60, int(round(float(plan["distance_km"]) * 1000.0)), true)
	zzt = LoadTrace.zz(zzt, "valley_session.gd travel_to_settlement:1538")
	_sync_market_prices_from_chronicle(to_settlement_id)
	zzt = LoadTrace.zz(zzt, "valley_session.gd travel_to_settlement:1539")
	var arrival_notices := arrive_at_settlement(player_slot, to_settlement_id)
	zzt = LoadTrace.zz(zzt, "valley_session.gd travel_to_settlement:1540")
	if surfaces != null and surfaces.has_player(player_slot):
		var j_err := surfaces.submit(player_slot, &"add_journal", {
			"kind": "travel",
			"title": String(plan["to_name"]),
			"body": "%s -> %s (%d d, %s)%s" % [String(plan["from_name"]), String(plan["to_name"]), days, encounter_kind,
				(" " + encounter_text) if encounter_text != "" else ""],
		})
		if j_err == "":
			surfaces.flush()
	zzt = LoadTrace.zz(zzt, "valley_session.gd travel_to_settlement:1549")
	if encounter_kind != "none" and notice_feed != null and notice_feed.has_slot(player_slot):
		var enc_ev := "CaravanLost" if encounter_kind in ["highwaymen", "deserters", "beast_on_kill"] else "CaravanRecovered"
		notice_feed.push_event(player_slot, enc_ev, {
			"settlement_id": to_settlement_id,
			"player_settlement_id": to_settlement_id,
			"in_settlement": true,
			"tick": now_tick,
			"now_ms": now_tick * 1000,
			"event_id": int((to_settlement_id ^ now_tick ^ (player_slot * 97)) & 0x7FFFFFFF),
			"importance": 0.55,
			"player_caused": false,
			"text": "%s (%s)" % [String(plan["to_name"]), encounter_text if encounter_text != "" else encounter_kind],
		})
	zzt = LoadTrace.zz(zzt, "valley_session.gd travel_to_settlement:1562")
	var trip := {
		"from_id": int(plan["from_id"]),
		"to_id": to_settlement_id,
		"from_name": String(plan["from_name"]),
		"to_name": String(plan["to_name"]),
		"distance_km": float(plan["distance_km"]),
		"travel_hours": float(plan["travel_hours"]),
		"travel_days": days,
		"mounted": bool(plan["mounted"]),
		"gait": String(plan["gait"]),
		"encounter_kind": encounter_kind,
		"encounter_text": encounter_text,
		"mode": "ferry" if by_water else "road",
		"arrival_notice_count": arrival_notices.size(),
		"tick": now_tick,
	}
	zzt = LoadTrace.zz(zzt, "valley_session.gd travel_to_settlement:1578")
	var hist: Array = travel_history_by_slot.get(player_slot, [])
	zzt = LoadTrace.zz(zzt, "valley_session.gd travel_to_settlement:1579")
	hist.append(trip)
	zzt = LoadTrace.zz(zzt, "valley_session.gd travel_to_settlement:1580")
	while hist.size() > 32:
		hist.remove_at(0)
	zzt = LoadTrace.zz(zzt, "valley_session.gd travel_to_settlement:1582")
	travel_history_by_slot[player_slot] = hist
	zzt = LoadTrace.zz(zzt, "valley_session.gd travel_to_settlement:1583")
	return {
		"ok": true,
		"trip": trip,
		"arrival_notices": arrival_notices,
		"encounter": encounter_kind,
		"tick": now_tick,
		"date": String(chronicle.call(&"get_date")) if chronicle != null and chronicle.has_method(&"get_date") else "",
	}


## Lazy-creates & joins `player_slot` on Wilderness Campcraft (G-6: shelter, hearth, recipes, whetstone, 3-watch night).
func ensure_campcraft_sim(player_slot: int = 0) -> CampcraftHearthSim:
	var zzt := Time.get_ticks_usec()
	if campcraft_sim == null:
		campcraft_sim = CampcraftHearthSim.new(world_seed)
		if not _staged_campcraft_state.is_empty():
			var enc_camp: Variant = RealmRng.encode_json_safe(_staged_campcraft_state, true)
			if enc_camp is Dictionary:
				campcraft_sim.import_state_dict_checked(enc_camp as Dictionary)
			_staged_campcraft_state = {}
	zzt = LoadTrace.zz(zzt, "valley_session.gd ensure_campcraft_sim:1602")
	if player_slot >= 0 and player_slot < SaveGame.SHARED_SECTION:
		if not (player_slot in campcraft_sim.active_slots()):
			campcraft_sim.register_slot(player_slot, {"display_name": "Traveller %d" % player_slot})
	zzt = LoadTrace.zz(zzt, "valley_session.gd ensure_campcraft_sim:1605")
	var ov_c := _JourneyKnobs.overrides_of(self)
	zzt = LoadTrace.zz(zzt, "valley_session.gd ensure_campcraft_sim:1606")
	if not ov_c.is_empty() and campcraft_sim.has_method(&"apply_knobs"):
		campcraft_sim.call(&"apply_knobs", ov_c)
	zzt = LoadTrace.zz(zzt, "valley_session.gd ensure_campcraft_sim:1608")
	return campcraft_sim


## Lazy-creates & joins `player_slot` on Wilderness Gathering (G-1/G-2/G-3: forage, mine, hunt obeying `player.gather_yield`).
func ensure_gather_sim(player_slot: int = 0) -> SgSession:
	var zzt := Time.get_ticks_usec()
	if gather_sim == null:
		gather_sim = SgSession.new(SgData.new(), world_seed, Vector3i(16, 8, 16))
		if chronicle != null:
			gather_sim.bind_chronicle(chronicle, active_settlement_id)
		var g_shared := ValleyExtendedSave._staged_of(self, "gather_shared")
		if not g_shared.is_empty():
			gather_sim.load_gath_shared_dict(g_shared)
			_staged_extended.erase("gather_shared")
		var g_vox := ValleyExtendedSave._staged_of(self, "gather_voxd")
		if not g_vox.is_empty():
			gather_sim.load_voxd_dict(g_vox, true)
			_staged_extended.erase("gather_voxd")
		var g_stlh := ValleyExtendedSave._staged_of(self, "gather_stlh")
		if not g_stlh.is_empty():
			gather_sim.load_stlh_dict(g_stlh)
			_staged_extended.erase("gather_stlh")
		var g_slots := ValleyExtendedSave._staged_of(self, "gather_slots")
		if not g_slots.is_empty():
			for sl_k: Variant in g_slots.keys():
				if g_slots[sl_k] is Dictionary:
					gather_sim.from_gath_slot_dict(int(sl_k), g_slots[sl_k])
			_staged_extended.erase("gather_slots")
		if not _staged_gather_state.is_empty():
			for sl_k: Variant in _staged_gather_state.keys():
				var sl_i := String(sl_k).to_int()
				if _staged_gather_state[sl_k] is Dictionary and not gather_sim.ledgers_by_slot.has(sl_i):
					gather_sim.from_gath_slot_dict(sl_i, _staged_gather_state[sl_k])
			_staged_gather_state = {}
	zzt = LoadTrace.zz(zzt, "valley_session.gd ensure_gather_sim:1641")
	if player_slot >= 0 and player_slot < SaveGame.SHARED_SECTION:
		if not gather_sim.ledgers_by_slot.has(player_slot):
			gather_sim.join_slot(player_slot, Vector3.ZERO)
		if game_session != null and game_session.slots != null and game_session.slots.is_active(player_slot):
			gather_sim.set_slot_agent(player_slot, int(game_session.slots.person_of(player_slot)))
	zzt = LoadTrace.zz(zzt, "valley_session.gd ensure_gather_sim:1646")
	migrate_gather_flora()
	zzt = LoadTrace.zz(zzt, "valley_session.gd ensure_gather_sim:1647")
	return gather_sim


## Pure headless wilderness gather action (forage / mine / hunt) obeying `player.gather_yield` & `RealmRng.STREAM_PLR_GATHER`.
func perform_gather_action(player_slot: int, kind: String, args: Dictionary = {}) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var sg := ensure_gather_sim(player_slot)
	zzt = LoadTrace.zz(zzt, "valley_session.gd perform_gather_action:1653")
	if sg == null:
		return {"ok": false, "error": "gather_sim unavailable"}
	zzt = LoadTrace.zz(zzt, "valley_session.gd perform_gather_action:1655")
	var ov := _JourneyKnobs.overrides_of(self)
	zzt = LoadTrace.zz(zzt, "valley_session.gd perform_gather_action:1656")
	var yield_mult := clampf(float(ov.get("player.gather_yield", 1.0)), 0.0, 3.0)
	zzt = LoadTrace.zz(zzt, "valley_session.gd perform_gather_action:1657")
	var seq := int(_gather_seq_by_slot.get(player_slot, 0)) + 1
	zzt = LoadTrace.zz(zzt, "valley_session.gd perform_gather_action:1658")
	_gather_seq_by_slot[player_slot] = seq
	zzt = LoadTrace.zz(zzt, "valley_session.gd perform_gather_action:1659")
	var biome := String(args.get("biome", active_hamlet_biome())).strip_edges().to_lower()
	zzt = LoadTrace.zz(zzt, "valley_session.gd perform_gather_action:1660")
	if biome == "":
		biome = "temperate_meadow"
	zzt = LoadTrace.zz(zzt, "valley_session.gd perform_gather_action:1662")
	var ent := (player_slot + 1) * 10007 + (biome.hash() & 0xFFFF)
	zzt = LoadTrace.zz(zzt, "valley_session.gd perform_gather_action:1663")
	var plr_seed := RealmRng.salt_seed(world_seed, RealmRng.sanitize_salt(ov.get("rng.salt.plr", 0)))
	zzt = LoadTrace.zz(zzt, "valley_session.gd perform_gather_action:1664")
	var item_id := "herbs"
	zzt = LoadTrace.zz(zzt, "valley_session.gd perform_gather_action:1665")
	var base_qty := 1
	zzt = LoadTrace.zz(zzt, "valley_session.gd perform_gather_action:1666")
	if kind == "mine":
		var tier := clampi(int(args.get("tool_tier", 1)), 1, 4)
		var ores := ["stone_ore", "iron_ore", "copper_ore", "coal_seam"]  # theme-lint: ok (SgSession gather resource id)
		item_id = String(ores[RealmRng.draw_int_range(plr_seed, ent, RealmRng.STREAM_PLR_GATHER, seq, 1, 0, ores.size() - 1)])
		base_qty = RealmRng.draw_int_range(plr_seed, ent, RealmRng.STREAM_PLR_GATHER, seq, 2, 1, 1 + tier)
	elif kind == "hunt":
		var drops := ["venison", "pelt", "boar_meat", "tallow"]
		item_id = String(drops[RealmRng.draw_int_range(plr_seed, ent, RealmRng.STREAM_PLR_GATHER, seq, 1, 0, drops.size() - 1)])
		base_qty = RealmRng.draw_int_range(plr_seed, ent, RealmRng.STREAM_PLR_GATHER, seq, 2, 1, 3)
	else:
		var flora := StationCraft.FORAGE_FLORA
		item_id = String(flora[RealmRng.draw_int_range(plr_seed, ent, RealmRng.STREAM_PLR_GATHER, seq, 1, 0, flora.size() - 1)])
		base_qty = RealmRng.draw_int_range(plr_seed, ent, RealmRng.STREAM_PLR_GATHER, seq, 2, 1, 3)
	zzt = LoadTrace.zz(zzt, "valley_session.gd perform_gather_action:1679")
	var qty := 0 if yield_mult <= 0.0 else maxi(1, int(round(float(base_qty) * yield_mult)))
	# Cloud W ledger: a forage pick is ItemLedger goods on the body (seen in the one inventory, weighed, taken by the
	# bench); the gather sim keeps only the world's side of it (its forage counters). Ore and game stay its records.
	zzt = LoadTrace.zz(zzt, "valley_session.gd perform_gather_action:1682")
	var in_ledger := kind == "forage" and m9_world != null and m9_world.item_ledger != null \
		and m9_world.item_ledger.is_slot_active(player_slot)
	zzt = LoadTrace.zz(zzt, "valley_session.gd perform_gather_action:1684")
	if qty > 0:
		if in_ledger:
			StationCraft.add_flora(self, player_slot, item_id, qty, StationCraft.SRC_GATHER)
		else:
			sg._credit_item(player_slot, item_id, qty)
	zzt = LoadTrace.zz(zzt, "valley_session.gd perform_gather_action:1689")
	return {
		"ok": true,
		"kind": kind,
		"biome": biome,
		"item_id": item_id,
		"qty": qty,
		"yield_mult": yield_mult,
		"in_ledger": in_ledger,
		"total_qty": m9_world.item_ledger.goods_count(player_slot, item_id) if in_ledger else sg.get_slot_item_qty(player_slot, item_id),
	}


## Old saves (and picks made before the slot had a ledger): the walked forage's flora counted in the gather sim's slot
## records moves into the ItemLedger once, live or still staged for the lazy gather sim. Returns the count moved.
func migrate_gather_flora() -> int:
	# A save carries a slot's gather records twice (GATH `gather_slots` and the valley chunk's `gather_state`) and
	# ensure_gather_sim uses the first it finds (live sim, then GATH, then the valley chunk): the same order here, so
	# the first copy moves and the later copies of that slot are only cleared.
	var zzt := Time.get_ticks_usec()
	var moved := 0
	zzt = LoadTrace.zz(zzt, "valley_session.gd migrate_gather_flora:1708")
	var done := {}
	zzt = LoadTrace.zz(zzt, "valley_session.gd migrate_gather_flora:1709")
	if gather_sim != null:
		for sl_v: Variant in gather_sim.ledgers_by_slot.keys():
			var rec: Variant = gather_sim.ledgers_by_slot[sl_v]
			if rec is Dictionary and (rec as Dictionary).get("items") is Dictionary:
				moved += StationCraft.migrate_gather_flora(self, int(sl_v), (rec as Dictionary)["items"])
			done[int(sl_v)] = true
	zzt = LoadTrace.zz(zzt, "valley_session.gd migrate_gather_flora:1715")
	for staged: Variant in [_staged_extended.get("gather_slots", {}), _staged_gather_state]:
		if not (staged is Dictionary):
			continue
		var here := {}
		for sl_k: Variant in (staged as Dictionary).keys():
			var sl_i := str(sl_k).to_int()
			var row: Variant = (staged as Dictionary)[sl_k]
			if row is Dictionary and (row as Dictionary).get("ledger") is Dictionary \
					and ((row as Dictionary)["ledger"] as Dictionary).get("items") is Dictionary:
				var items: Dictionary = ((row as Dictionary)["ledger"] as Dictionary)["items"]
				if done.has(sl_i):
					for id: String in StationCraft.FORAGE_FLORA:
						items.erase(id)
				else:
					moved += StationCraft.migrate_gather_flora(self, sl_i, items)
			here[sl_i] = true
		done.merge(here)
	zzt = LoadTrace.zz(zzt, "valley_session.gd migrate_gather_flora:1732")
	return moved


## Lazy-creates & joins `player_slot` on ElectionCampaignSim (G-45), auto-seeding a Chronicle-backed council seat.
func ensure_election_sim(player_slot: int = 0) -> ElectionCampaignSim:
	var zzt := Time.get_ticks_usec()
	if election_sim == null:
		election_sim = ElectionCampaignSim.new(world_seed, notice_feed)
		if not _staged_election_state.is_empty():
			var staged_e: Dictionary = _staged_election_state.duplicate(false)
			staged_e["campaigns"] = RealmRng.encode_json_safe(staged_e.get("campaigns", {}), true)
			staged_e["slot_ledgers"] = RealmRng.encode_json_safe(staged_e.get("slot_ledgers", {}), true)
			election_sim.import_state_dict(staged_e)
			_staged_election_state = {}
		if election_sim.campaigns.is_empty() and chronicle != null:
			var electors: Array = []
			var npc_cands: Array = []
			var raw_n: Array = chronicle.call(&"get_notables", 0) if chronicle.has_method(&"get_notables") else []
			var idx := 0
			for nv: Variant in raw_n:
				if not (nv is Dictionary):
					continue
				var n: Dictionary = nv
				var nid := int(n.get("id", idx + 1))
				if idx < 2:
					npc_cands.append({
						"id": "npc_%d" % nid,
						"name": String(n.get("name", "Candidate %d" % (idx + 1))),
						"platform_id": "low_levy" if idx == 0 else "strong_watch",
					})
				elif electors.size() < 7:
					electors.append({
						"id": nid,
						"name": String(n.get("name", "Elector %d" % (electors.size() + 1))),
						"traits": (n.get("traits", {}) as Dictionary).duplicate(true) if n.get("traits") is Dictionary else {},
					})
				idx += 1
			if npc_cands.is_empty():
				npc_cands = [
					{"id": "npc_1", "name": "Alder", "platform_id": "low_levy"},
					{"id": "npc_2", "name": "Cuthwin", "platform_id": "strong_watch"},
				]
			if electors.is_empty():
				for ei in range(5):
					electors.append({"id": 500 + ei, "name": "Burgher %d" % (ei + 1), "traits": {"honest": 20}})
			var sid := active_settlement_id if active_settlement_id > 0 else 1
			election_sim.open_campaign("seat_%d" % sid, sid, electors, npc_cands, 14)
	zzt = LoadTrace.zz(zzt, "valley_session.gd ensure_election_sim:1778")
	if player_slot >= 0 and player_slot < SaveGame.SHARED_SECTION:
		election_sim.join_slot(player_slot)
	zzt = LoadTrace.zz(zzt, "valley_session.gd ensure_election_sim:1780")
	return election_sim


## Lazy-builds and joins `player_slot` on the Chronicle-backed MaritimeShippingSim (applying staged Format-3 state if any).
func ensure_maritime_sim(player_slot: int, display_name: String = "Wayfarer") -> MaritimeShippingSim:
	var zzt := Time.get_ticks_usec()
	if chronicle == null:
		return null
	zzt = LoadTrace.zz(zzt, "valley_session.gd ensure_maritime_sim:1787")
	if maritime_sim == null:
		maritime_sim = MaritimeShippingSim.new(world_seed, _current_chronicle_tick())
		maritime_sim.attach_notice_feed(notice_feed)
		maritime_sim.sync_from_chronicle(chronicle)
		if weather_sim != null:
			maritime_sim.sync_weather_from_climate(weather_sim)
		if not _staged_maritime_state.is_empty():
			maritime_sim.import_state_dict(_staged_maritime_state, true)
			_staged_maritime_state = {}
		var mov := _JourneyKnobs.overrides_of(self)
		if not mov.is_empty() and maritime_sim.has_method(&"apply_knobs"):
			maritime_sim.call(&"apply_knobs", mov)
	zzt = LoadTrace.zz(zzt, "valley_session.gd ensure_maritime_sim:1799")
	if not maritime_sim.is_slot_active(player_slot):
		var pid := int(game_session.slots.person_of(player_slot)) if game_session.slots.is_active(player_slot) else (1000 + player_slot)
		maritime_sim.join_slot(player_slot, pid, display_name, maxi(0, purse.coin(player_slot)) if purse != null else 800)
	zzt = LoadTrace.zz(zzt, "valley_session.gd ensure_maritime_sim:1802")
	_sync_purse_mirrors()
	zzt = LoadTrace.zz(zzt, "valley_session.gd ensure_maritime_sim:1803")
	if purse != null and surfaces != null and surfaces.has_player(player_slot):
		purse.reconcile(player_slot)
	zzt = LoadTrace.zz(zzt, "valley_session.gd ensure_maritime_sim:1805")
	return maritime_sim


## Lazy-builds and joins `player_slot` on the Chronicle-backed ShipyardArmadaSim (applying staged Format-3 state if any).
func ensure_shipyard_sim(player_slot: int, display_name: String = "Wayfarer") -> ShipyardArmadaSim:
	var zzt := Time.get_ticks_usec()
	if chronicle == null:
		return null
	zzt = LoadTrace.zz(zzt, "valley_session.gd ensure_shipyard_sim:1812")
	if shipyard_sim == null:
		var yr := int(chronicle.call(&"get_year")) if chronicle.has_method(&"get_year") else 104
		shipyard_sim = ShipyardArmadaSim.new(world_seed, _current_chronicle_tick(), yr)
		shipyard_sim.attach_notice_feed(notice_feed)
		if weather_sim != null:
			shipyard_sim.attach_weather_sim(weather_sim)
		if m9_world != null and m9_world.item_ledger != null:
			shipyard_sim.attach_item_ledger(m9_world.item_ledger)
		if maritime_sim != null:
			shipyard_sim.attach_maritime_sim(maritime_sim)
		if hub_m8 != null and hub_m8.civic != null:
			shipyard_sim.attach_economy_sim(hub_m8.civic)
		shipyard_sim.sync_from_chronicle(chronicle)
		if not _staged_shipyard_state.is_empty():
			shipyard_sim.import_state_dict(_staged_shipyard_state, true)
			_staged_shipyard_state = {}
		var sov := _JourneyKnobs.overrides_of(self)
		if not sov.is_empty() and shipyard_sim.has_method(&"apply_knobs"):
			shipyard_sim.call(&"apply_knobs", sov)
	zzt = LoadTrace.zz(zzt, "valley_session.gd ensure_shipyard_sim:1831")
	if not shipyard_sim.has_slot(player_slot):
		var pid := int(game_session.slots.person_of(player_slot)) if game_session.slots.is_active(player_slot) else (1000 + player_slot)
		shipyard_sim.join_slot(player_slot, pid, display_name, maxi(0, purse.coin(player_slot)) if purse != null else 1000)
	zzt = LoadTrace.zz(zzt, "valley_session.gd ensure_shipyard_sim:1834")
	_sync_purse_mirrors()
	zzt = LoadTrace.zz(zzt, "valley_session.gd ensure_shipyard_sim:1835")
	if purse != null and surfaces != null and surfaces.has_player(player_slot):
		purse.reconcile(player_slot)
	zzt = LoadTrace.zz(zzt, "valley_session.gd ensure_shipyard_sim:1837")
	return shipyard_sim


# ==============================================================================
# Wave 6 Extended Pure-Headless Subsystem Getters & Hardship/Day-Tick Wiring
# ==============================================================================

func ensure_heist_sim(player_slot: int = 0) -> LockpickTrapStealthSim:
	var zzt := Time.get_ticks_usec()
	if heist_sim == null:
		heist_sim = LockpickTrapStealthSim.new(world_seed ^ 0x517A)
		if game_session != null and game_session.slots != null:
			heist_sim.bind_player_slots(game_session.slots)
		var st_h := ValleyExtendedSave._staged_of(self, "heist_state")
		if not st_h.is_empty():
			var enc_h: Variant = RealmRng.encode_json_safe(st_h, true)
			if enc_h is Dictionary:
				heist_sim.import_state_dict_checked(enc_h as Dictionary)
			_staged_extended.erase("heist_state")
		var hs_ov := _JourneyKnobs.overrides_of(self)
		if not hs_ov.is_empty() and heist_sim.has_method(&"apply_knobs"):
			heist_sim.call(&"apply_knobs", hs_ov)
		if heist_sim._locks.is_empty():
			heist_sim.add_lock("lock_strongbox_01", "guild_strongbox", 4000, 4000, settlement_name(active_settlement_id))  # theme-lint: ok (LockpickTrapStealthSim lock tier)
			heist_sim.add_lock("lock_vault_02", "treasury_wardlock", 9000, 6000, settlement_name(active_settlement_id))
		if heist_sim._traps.is_empty():
			heist_sim.add_trap("trap_tripwire_01", "tripwire_crossbow", 3200, 3800)  # theme-lint: ok (LockpickTrapStealthSim trap type)
			heist_sim.add_trap("trap_dart_02", "poison_needle_catch", 7800, 5600)
	zzt = LoadTrace.zz(zzt, "valley_session.gd ensure_heist_sim:1864")
	if player_slot >= 0 and player_slot < SaveGame.SHARED_SECTION:
		if not (player_slot in heist_sim.active_slots()):
			heist_sim.register_slot(player_slot, {"display_name": "Traveller %d" % player_slot})
		if prefs_store != null:
			heist_sim.sync_client_prefs(player_slot, prefs_store)
	zzt = LoadTrace.zz(zzt, "valley_session.gd ensure_heist_sim:1869")
	return heist_sim


func ensure_codex(player_slot: int = 0) -> WorldCodexModel:
	var zzt := Time.get_ticks_usec()
	if codex == null:
		codex = WorldCodexModel.new(world_seed, chronicle, false)
		codex.attach_notice_feed(notice_feed)
		codex.enable_living_pillars(true, chronicle)
		var st_c := ValleyExtendedSave._staged_of(self, "codex_state")
		if not st_c.is_empty():
			codex.import_state_dict(st_c, true)
			_staged_extended.erase("codex_state")
	zzt = LoadTrace.zz(zzt, "valley_session.gd ensure_codex:1881")
	if player_slot >= 0 and player_slot < SaveGame.SHARED_SECTION:
		if not codex.has_slot(player_slot):
			codex.register_slot(player_slot)
	zzt = LoadTrace.zz(zzt, "valley_session.gd ensure_codex:1884")
	return codex


func ensure_horsemanship(player_slot: int = 0) -> HorsemanshipStablesSim:
	var zzt := Time.get_ticks_usec()
	if horsemanship_sim == null:
		horsemanship_sim = HorsemanshipStablesSim.new(world_seed ^ 0x4852)
		var st_hs := ValleyExtendedSave._staged_of(self, "horsemanship_state")
		if not st_hs.is_empty():
			var enc_hs: Variant = RealmRng.encode_json_safe(st_hs, true)
			if enc_hs is Dictionary:
				horsemanship_sim.import_state_dict_checked(enc_hs as Dictionary)
			_staged_extended.erase("horsemanship_state")
	zzt = LoadTrace.zz(zzt, "valley_session.gd ensure_horsemanship:1896")
	if player_slot >= 0 and player_slot < SaveGame.SHARED_SECTION:
		if not horsemanship_sim.has_slot(player_slot):
			var pid := int(game_session.slots.person_of(player_slot)) if (game_session != null and game_session.slots.is_active(player_slot)) else (1000 + player_slot)
			horsemanship_sim.register_slot(player_slot, pid)
	zzt = LoadTrace.zz(zzt, "valley_session.gd ensure_horsemanship:1900")
	return horsemanship_sim


func ensure_retinue(player_slot: int = 0) -> CompanionRetinueSim:
	var zzt := Time.get_ticks_usec()
	if retinue_sim == null:
		retinue_sim = CompanionRetinueSim.new(world_seed ^ 0x5245, game_session.slots if game_session != null else null)
		var st_rt := ValleyExtendedSave._staged_of(self, "retinue_state")
		if not st_rt.is_empty():
			var enc_rt: Variant = RealmRng.encode_json_safe(st_rt, true)
			if enc_rt is Dictionary:
				retinue_sim.import_state_dict(enc_rt as Dictionary)
			_staged_extended.erase("retinue_state")
	zzt = LoadTrace.zz(zzt, "valley_session.gd ensure_retinue:1912")
	if player_slot >= 0 and player_slot < SaveGame.SHARED_SECTION:
		if not retinue_sim.slot_retinues.has(player_slot):
			var pid := int(game_session.slots.person_of(player_slot)) if (game_session != null and game_session.slots.is_active(player_slot)) else (1000 + player_slot)
			retinue_sim.register_slot(player_slot, pid)
	zzt = LoadTrace.zz(zzt, "valley_session.gd ensure_retinue:1916")
	return retinue_sim


func ensure_ecology(player_slot: int = 0) -> WildlifeEcologySim:
	var zzt := Time.get_ticks_usec()
	if ecology_sim == null:
		ecology_sim = WildlifeEcologySim.new(world_seed ^ 0x4543, 1000, game_session.slots if game_session != null else null)
		var st_ec := ValleyExtendedSave._staged_of(self, "ecology_state")
		if not st_ec.is_empty():
			var enc_ec: Variant = RealmRng.encode_json_safe(st_ec, true)
			if enc_ec is Dictionary:
				ecology_sim.import_state_dict(enc_ec as Dictionary)
			_staged_extended.erase("ecology_state")
		var ec_ov := _JourneyKnobs.overrides_of(self)
		if not ec_ov.is_empty() and ecology_sim.has_method(&"apply_knobs"):
			ecology_sim.call(&"apply_knobs", ec_ov)
	zzt = LoadTrace.zz(zzt, "valley_session.gd ensure_ecology:1931")
	if player_slot >= 0 and player_slot < SaveGame.SHARED_SECTION:
		var pid := int(game_session.slots.person_of(player_slot)) if (game_session != null and game_session.slots.is_active(player_slot)) else (1000 + player_slot)
		ecology_sim.register_hunter_slot(player_slot, pid)
	zzt = LoadTrace.zz(zzt, "valley_session.gd ensure_ecology:1934")
	return ecology_sim


func ensure_puzzle_engine(player_slot: int = 0) -> DungeonPuzzleEngine:
	var zzt := Time.get_ticks_usec()
	if puzzle_engine == null:
		puzzle_engine = DungeonPuzzleEngine.new(world_seed ^ 0x505A, "Vault of %s" % settlement_name(active_settlement_id))
		var st_pz := ValleyExtendedSave._staged_of(self, "puzzle_state")
		if not st_pz.is_empty():
			var enc_pz: Variant = RealmRng.encode_json_safe(st_pz, true)
			if enc_pz is Dictionary:
				puzzle_engine.import_state_dict_checked(enc_pz as Dictionary)
			_staged_extended.erase("puzzle_state")
	zzt = LoadTrace.zz(zzt, "valley_session.gd ensure_puzzle_engine:1946")
	if player_slot >= 0 and player_slot < SaveGame.SHARED_SECTION:
		if not (player_slot in puzzle_engine.active_slots()):
			var pid := int(game_session.slots.person_of(player_slot)) if (game_session != null and game_session.slots.is_active(player_slot)) else (1000 + player_slot)
			puzzle_engine.register_slot(player_slot, pid)
	zzt = LoadTrace.zz(zzt, "valley_session.gd ensure_puzzle_engine:1950")
	return puzzle_engine


func ensure_boss_sim(player_slot: int = 0) -> BossEncounterSim:
	var zzt := Time.get_ticks_usec()
	if boss_sim == null:
		var yr := int(chronicle.call(&"get_year")) if (chronicle != null and chronicle.has_method(&"get_year")) else 100
		boss_sim = BossEncounterSim.new(world_seed ^ 0x424F, _current_chronicle_tick(), yr)
		boss_sim.attach_notice_feed(notice_feed)
		if m9_world != null and m9_world.armour != null:
			boss_sim.armour_materials = m9_world.armour
		if chronicle != null:
			boss_sim.sync_from_chronicle(chronicle)
		var st_bs := ValleyExtendedSave._staged_of(self, "boss_state")
		if not st_bs.is_empty():
			boss_sim.import_state_dict(st_bs, true)
			_staged_extended.erase("boss_state")
		var bs_ov := _JourneyKnobs.overrides_of(self)
		if not bs_ov.is_empty() and boss_sim.has_method(&"apply_knobs"):
			boss_sim.call(&"apply_knobs", bs_ov)
		if boss_sim.bosses.is_empty():
			boss_sim.generate_chronicle_bosses(chronicle)
	zzt = LoadTrace.zz(zzt, "valley_session.gd ensure_boss_sim:1971")
	if player_slot >= 0 and player_slot < SaveGame.SHARED_SECTION:
		if not boss_sim.is_slot_active(player_slot):
			var pid := int(game_session.slots.person_of(player_slot)) if (game_session != null and game_session.slots.is_active(player_slot)) else (1000 + player_slot)
			boss_sim.join_slot(player_slot, pid, "Traveller %d" % player_slot)
	zzt = LoadTrace.zz(zzt, "valley_session.gd ensure_boss_sim:1975")
	return boss_sim


func ensure_astronomy_sim(player_slot: int = 0) -> AstronomyOmensSim:
	var zzt := Time.get_ticks_usec()
	if astronomy_sim == null:
		var w_str := weather_sim.weather_state if weather_sim != null else "clear"
		astronomy_sim = AstronomyOmensSim.new(world_seed ^ 0x4153, _current_chronicle_tick(), w_str)
		astronomy_sim.attach_notice_feed(notice_feed)
		var st_as := ValleyExtendedSave._staged_of(self, "astronomy_state")
		if not st_as.is_empty():
			astronomy_sim.import_state_dict(st_as, true)
			_staged_extended.erase("astronomy_state")
		var as_ov := _JourneyKnobs.overrides_of(self)
		if not as_ov.is_empty() and astronomy_sim.has_method(&"apply_knobs"):
			astronomy_sim.call(&"apply_knobs", as_ov)
	zzt = LoadTrace.zz(zzt, "valley_session.gd ensure_astronomy_sim:1990")
	if player_slot >= 0 and player_slot < SaveGame.SHARED_SECTION:
		if not astronomy_sim.has_slot(player_slot):
			astronomy_sim.register_slot(player_slot, "Slot_%d" % player_slot, settlement_culture(active_settlement_id))
	zzt = LoadTrace.zz(zzt, "valley_session.gd ensure_astronomy_sim:1993")
	return astronomy_sim


func ensure_lair_sim(player_slot: int = 0) -> LairSim:
	var zzt := Time.get_ticks_usec()
	if lair_sim == null:
		var md := MonsterData.new()
		md.load_all()
		lair_sim = LairSim.new(md, world_seed ^ 0x4C41)
		if chronicle != null:
			lair_sim.bind_chronicle(chronicle, active_settlement_id)
		var st_ls := ValleyExtendedSave._staged_of(self, "lair_shared")
		if not st_ls.is_empty():
			lair_sim.load_shared_dict(st_ls)
			_staged_extended.erase("lair_shared")
		var st_lsl := ValleyExtendedSave._staged_of(self, "lair_slots")
		if not st_lsl.is_empty():
			for sk: Variant in st_lsl.keys():
				if st_lsl[sk] is Dictionary:
					lair_sim.from_slot_save_dict(int(sk), st_lsl[sk])
			_staged_extended.erase("lair_slots")
		var ls_ov := _JourneyKnobs.overrides_of(self)
		if not ls_ov.is_empty() and lair_sim.has_method(&"apply_knobs"):
			lair_sim.call(&"apply_knobs", ls_ov)
		if lair_sim.settlements_by_id.is_empty():
			var sid := active_settlement_id if active_settlement_id != 0 else 1
			lair_sim.add_settlement(sid, settlement_name(sid), Vector2.ZERO)
		if lair_sim.lairs_by_id.is_empty():
			lair_sim.add_lair(101, "wolf", "wolf_den", Vector2(2.4, 1.8), 8)
			lair_sim.add_lair(102, "dire_boar", "wallow", Vector2(-3.1, 2.5), 6)
	zzt = LoadTrace.zz(zzt, "valley_session.gd ensure_lair_sim:2022")
	if player_slot >= 0 and player_slot < SaveGame.SHARED_SECTION:
		lair_sim.register_player_slot(player_slot)
	zzt = LoadTrace.zz(zzt, "valley_session.gd ensure_lair_sim:2024")
	return lair_sim


func ensure_prefs_store() -> ClientPrefsStore:
	var zzt := Time.get_ticks_usec()
	if prefs_store == null:
		prefs_store = ClientPrefsStore.new(true)
		var st_cp := ValleyExtendedSave._staged_of(self, "client_prefs_slots")
		if not st_cp.is_empty():
			for sk: Variant in st_cp.keys():
				if st_cp[sk] is Dictionary:
					prefs_store.from_dict(int(sk), st_cp[sk])
			_staged_extended.erase("client_prefs_slots")
	zzt = LoadTrace.zz(zzt, "valley_session.gd ensure_prefs_store:2036")
	return prefs_store


func ensure_input_binder() -> InputBinder:
	var zzt := Time.get_ticks_usec()
	if input_binder == null:
		input_binder = InputBinder.new(true)
	zzt = LoadTrace.zz(zzt, "valley_session.gd ensure_input_binder:2042")
	return input_binder


func ensure_autosave_manager() -> AutosaveManager:
	var zzt := Time.get_ticks_usec()
	if autosave_manager == null:
		autosave_manager = AutosaveManager.new(ensure_prefs_store())
	zzt = LoadTrace.zz(zzt, "valley_session.gd ensure_autosave_manager:2048")
	return autosave_manager


func get_hardship_record(player_slot: int = 0) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if hardship_imprints_by_slot.get(player_slot) is Dictionary:
		return (hardship_imprints_by_slot[player_slot] as Dictionary).duplicate(true)
	zzt = LoadTrace.zz(zzt, "valley_session.gd get_hardship_record:2054")
	return {"slot": player_slot, "life_events": [], "imprint": {}, "trait_deltas": {}, "barks": []}


## Evaluates and persists a bounded `HardshipImprint` life event for `player_slot` (G-44), obeying `people.hardship_imprint`.
func record_life_hardship(player_slot: int, kind: String, ctx: Dictionary = {}) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var ov := _JourneyKnobs.overrides_of(self)
	zzt = LoadTrace.zz(zzt, "valley_session.gd record_life_hardship:2060")
	var enabled := bool(ov.get("people.hardship_imprint", true))
	zzt = LoadTrace.zz(zzt, "valley_session.gd record_life_hardship:2061")
	var rec := get_hardship_record(player_slot)
	zzt = LoadTrace.zz(zzt, "valley_session.gd record_life_hardship:2062")
	var life_events: Array = (rec.get("life_events", []) as Array).duplicate(true)
	zzt = LoadTrace.zz(zzt, "valley_session.gd record_life_hardship:2063")
	var now_t := _current_chronicle_tick()
	zzt = LoadTrace.zz(zzt, "valley_session.gd record_life_hardship:2064")
	var cur_yr := int(chronicle.call(&"get_year")) if (chronicle != null and chronicle.has_method(&"get_year")) else 100
	zzt = LoadTrace.zz(zzt, "valley_session.gd record_life_hardship:2065")
	var sid := int(ctx.get("settlement_id", slot_locations.get(player_slot, active_settlement_id)))
	zzt = LoadTrace.zz(zzt, "valley_session.gd record_life_hardship:2066")
	var ev_map := {
		"gaol": "imprisoned",
		"bankruptcy": "famine",
		"exile": "raid",
		"defeat": "battle_loss",
		"drowned": "flood",
		"acute_illness": "plague",
	}
	zzt = LoadTrace.zz(zzt, "valley_session.gd record_life_hardship:2074")
	var mapped_kind := String(ev_map.get(kind, kind))
	zzt = LoadTrace.zz(zzt, "valley_session.gd record_life_hardship:2075")
	life_events.append({
		"kind": mapped_kind,
		"source_kind": kind,
		"place": sid,
		"tick": now_t,
		"year": cur_yr,
		"severity": clampf(float(ctx.get("severity", 1.0)), 0.1, 3.0),
	})
	zzt = LoadTrace.zz(zzt, "valley_session.gd record_life_hardship:2083")
	while life_events.size() > 32:
		life_events.remove_at(0)
	zzt = LoadTrace.zz(zzt, "valley_session.gd record_life_hardship:2085")
	var pid := int(game_session.slots.person_of(player_slot)) if (game_session != null and game_session.slots.is_active(player_slot)) else (1000 + player_slot)
	zzt = LoadTrace.zz(zzt, "valley_session.gd record_life_hardship:2086")
	var person := {
		"id": pid,
		"birth_year": maxi(1, cur_yr - 18),
		"residence": sid,
		"settlement_id": sid,
		"traits": {},
	}
	zzt = LoadTrace.zz(zzt, "valley_session.gd record_life_hardship:2093")
	var ev_all: Array = life_events.duplicate(true)
	zzt = LoadTrace.zz(zzt, "valley_session.gd record_life_hardship:2094")
	if chronicle != null:
		for cev: Variant in HardshipImprint.events_from_chronicle(chronicle):
			ev_all.append(cev)
	zzt = LoadTrace.zz(zzt, "valley_session.gd record_life_hardship:2097")
	var evaluated: Dictionary = HardshipImprint.evaluate(world_seed, person, ev_all) if enabled else {"enabled": false, "trait_deltas": {}, "barks": []}
	zzt = LoadTrace.zz(zzt, "valley_session.gd record_life_hardship:2098")
	var out := {
		"slot": player_slot,
		"enabled": enabled,
		"life_events": life_events,
		"imprint": evaluated,
		"trait_deltas": (evaluated.get("trait_deltas", {}) as Dictionary).duplicate(true) if evaluated.get("trait_deltas") is Dictionary else {},
		"barks": (evaluated.get("barks", []) as Array).duplicate(true) if evaluated.get("barks") is Array else [],
		"last_kind": kind,
		"last_tick": now_t,
	}
	zzt = LoadTrace.zz(zzt, "valley_session.gd record_life_hardship:2108")
	hardship_imprints_by_slot[player_slot] = out
	zzt = LoadTrace.zz(zzt, "valley_session.gd record_life_hardship:2109")
	return out.duplicate(true)


## Lazy facade over the 12 flagship Tier-2 M12 institutional simulations (Royal Mint, Craft Guilds,
## Market Auctions, Plague Medicine, Intrigue Network, Noble Dynasties, Royal Assize, Arcane Academy,
## Cathedral Megaprojects, Travelling Troupes, Rumour Contracts, Universities). Persisted in RSCH.
func ensure_institutions_hub(player_slot: int = 0) -> Object:
	var zzt := Time.get_ticks_usec()
	if institutions_hub == null:
		var yr := int(chronicle.call(&"get_year")) if (chronicle != null and chronicle.has_method(&"get_year")) else 100
		institutions_hub = _InstitutionalRealmHub.new(world_seed ^ 0x494E, _current_chronicle_tick(), yr)
		if chronicle != null and institutions_hub.has_method(&"attach_chronicle"):
			institutions_hub.call(&"attach_chronicle", chronicle)
		var st_ih := ValleyExtendedSave._staged_of(self, "institutional_state")
		if not st_ih.is_empty():
			institutions_hub.call(&"from_dict", st_ih)
			_staged_extended.erase("institutional_state")
		var ih_ov := _JourneyKnobs.overrides_of(self)
		if not ih_ov.is_empty() and institutions_hub.has_method(&"apply_knobs"):
			institutions_hub.call(&"apply_knobs", ih_ov)
	zzt = LoadTrace.zz(zzt, "valley_session.gd ensure_institutions_hub:2128")
	if player_slot >= 0 and player_slot < SaveGame.SHARED_SECTION:
		var pid := int(game_session.slots.person_of(player_slot)) if (game_session != null and game_session.slots.is_active(player_slot)) else (1000 + player_slot)
		var coin_cp := int(purse.coin(player_slot)) if purse != null else 1000
		var cult := settlement_culture(int(slot_locations.get(player_slot, active_settlement_id)))
		institutions_hub.call(&"join_slot", player_slot, pid, "Slot_%d" % player_slot, maxi(coin_cp, 1000), cult)
	zzt = LoadTrace.zz(zzt, "valley_session.gd ensure_institutions_hub:2133")
	return institutions_hub


## Lazy facade over the next 12 flagship Tier-2 M12 frontier, estate, craft, trade & mercenary simulations
## (Manor Estates, Mining Foundry, Culinary Brewing, Herbalism, Excavation, Caravan Routes, Cartography,
## Post Roads, Festival Tourneys, Monastic Abbeys, Library Press, Mercenary Companies). Persisted in RSCH.
func ensure_enterprise_hub(player_slot: int = 0) -> Object:
	var zzt := Time.get_ticks_usec()
	if enterprise_hub == null:
		var yr := int(chronicle.call(&"get_year")) if (chronicle != null and chronicle.has_method(&"get_year")) else 100
		enterprise_hub = _RealmEnterpriseHub.new(world_seed ^ 0x454E, _current_chronicle_tick(), yr)
		if chronicle != null and enterprise_hub.has_method(&"attach_chronicle"):
			enterprise_hub.call(&"attach_chronicle", chronicle)
		var eh_ov := _JourneyKnobs.overrides_of(self)
		if not eh_ov.is_empty() and enterprise_hub.has_method(&"apply_knobs"):
			enterprise_hub.call(&"apply_knobs", eh_ov)
		var st_eh := ValleyExtendedSave._staged_of(self, "enterprise_state")
		if not st_eh.is_empty():
			enterprise_hub.call(&"from_dict", st_eh)
			_staged_extended.erase("enterprise_state")
	zzt = LoadTrace.zz(zzt, "valley_session.gd ensure_enterprise_hub:2152")
	if player_slot >= 0 and player_slot < SaveGame.SHARED_SECTION:
		var pid := int(game_session.slots.person_of(player_slot)) if (game_session != null and game_session.slots.is_active(player_slot)) else (1000 + player_slot)
		var coin_cp := int(purse.coin(player_slot)) if purse != null else 1500
		var cult := settlement_culture(int(slot_locations.get(player_slot, active_settlement_id)))
		enterprise_hub.call(&"join_slot", player_slot, pid, "Slot_%d" % player_slot, maxi(coin_cp, 1500), cult)
	zzt = LoadTrace.zz(zzt, "valley_session.gd ensure_enterprise_hub:2157")
	return enterprise_hub


## Lazy facade over 12 Tier-2 M12 martial, civic & frontier simulations (Archery Militia, Chivalric Order,
## Siege Fortifications, Grand Tournament, Cadastral Domesday, Underworld Heists, Canal Locks, Caravanserai,
## Wilderness Expeditions, Signal Relays, Stone Bridges, Shipwreck Salvage). Persisted in RSCH.
func ensure_civic_martial_hub(player_slot: int = 0) -> Object:
	var zzt := Time.get_ticks_usec()
	if civic_martial_hub == null:
		var yr := int(chronicle.call(&"get_year")) if (chronicle != null and chronicle.has_method(&"get_year")) else 100
		civic_martial_hub = _RealmCivicMartialHub.new(world_seed ^ 0x434D, _current_chronicle_tick(), yr)
		var led_cm: ItemLedger = m9_world.item_ledger if m9_world != null else null
		if civic_martial_hub.has_method(&"attach_world_refs"):
			civic_martial_hub.call(&"attach_world_refs", chronicle, notice_feed, led_cm, weather_sim)
		var st_cm := ValleyExtendedSave._staged_of(self, "civic_martial_state")
		if not st_cm.is_empty():
			civic_martial_hub.call(&"from_dict", st_cm)
			_staged_extended.erase("civic_martial_state")
	zzt = LoadTrace.zz(zzt, "valley_session.gd ensure_civic_martial_hub:2174")
	if player_slot >= 0 and player_slot < SaveGame.SHARED_SECTION:
		var pid := int(game_session.slots.person_of(player_slot)) if (game_session != null and game_session.slots.is_active(player_slot)) else (1000 + player_slot)
		var coin_cp := int(purse.coin(player_slot)) if purse != null else 3000
		var cult := settlement_culture(int(slot_locations.get(player_slot, active_settlement_id)))
		civic_martial_hub.call(&"join_slot", player_slot, pid, "Slot_%d" % player_slot, maxi(coin_cp, 3000), cult)
	zzt = LoadTrace.zz(zzt, "valley_session.gd ensure_civic_martial_hub:2179")
	return civic_martial_hub


## Lazy facade over 12 Tier-2 M12 guild & artisan craft simulations (Royal Armoury, Goldsmith Lapidary,
## Ceramics Majolica, Chandlers Perfumery, Buon Fresco, Horology & Bells, Luthier & Organs, Optics & Lenses,
## Papermill & Vellum, Sculptor Foundry, Tannery & Saddlery, Wheelwright Carriages). Persisted in RSCH.
func ensure_artisans_hub(player_slot: int = 0) -> Object:
	var zzt := Time.get_ticks_usec()
	if artisans_hub == null:
		var yr := int(chronicle.call(&"get_year")) if (chronicle != null and chronicle.has_method(&"get_year")) else 100
		artisans_hub = _RealmArtisansHub.new(world_seed ^ 0x4152, _current_chronicle_tick(), yr)
		var led_ar: ItemLedger = m9_world.item_ledger if m9_world != null else null
		if artisans_hub.has_method(&"attach_world_refs"):
			artisans_hub.call(&"attach_world_refs", chronicle, notice_feed, led_ar, weather_sim)
		var st_ar := ValleyExtendedSave._staged_of(self, "artisans_state")
		if not st_ar.is_empty():
			artisans_hub.call(&"from_dict", st_ar)
			_staged_extended.erase("artisans_state")
	zzt = LoadTrace.zz(zzt, "valley_session.gd ensure_artisans_hub:2196")
	if player_slot >= 0 and player_slot < SaveGame.SHARED_SECTION:
		var pid := int(game_session.slots.person_of(player_slot)) if (game_session != null and game_session.slots.is_active(player_slot)) else (1000 + player_slot)
		var coin_cp := int(purse.coin(player_slot)) if purse != null else 4000
		var cult := settlement_culture(int(slot_locations.get(player_slot, active_settlement_id)))
		artisans_hub.call(&"join_slot", player_slot, pid, "Slot_%d" % player_slot, maxi(coin_cp, 4000), cult)
	zzt = LoadTrace.zz(zzt, "valley_session.gd ensure_artisans_hub:2201")
	return artisans_hub


## Lazy facade over 9 Tier-2 M12 rural estate, harvest & agricultural works simulations (Forestry & Glassworks,
## Hydropower Mills, Polder Dykes, Saltworks & Fishery, Viticulture, Aquavitae Distillery, Royal Apiary,
## Botanical Orangery, Royal Icehouse). Persisted in RSCH.
func ensure_agrarian_hub(player_slot: int = 0) -> Object:
	var zzt := Time.get_ticks_usec()
	if agrarian_hub == null:
		var yr := int(chronicle.call(&"get_year")) if (chronicle != null and chronicle.has_method(&"get_year")) else 100
		agrarian_hub = _RealmAgrarianHub.new(world_seed ^ 0x4147, _current_chronicle_tick(), yr)
		var led_ag: ItemLedger = m9_world.item_ledger if m9_world != null else null
		if agrarian_hub.has_method(&"attach_world_refs"):
			agrarian_hub.call(&"attach_world_refs", chronicle, notice_feed, led_ag, weather_sim)
		var st_ag := ValleyExtendedSave._staged_of(self, "agrarian_state")
		if not st_ag.is_empty():
			agrarian_hub.call(&"from_dict", st_ag)
			_staged_extended.erase("agrarian_state")
	zzt = LoadTrace.zz(zzt, "valley_session.gd ensure_agrarian_hub:2218")
	if player_slot >= 0 and player_slot < SaveGame.SHARED_SECTION:
		var pid := int(game_session.slots.person_of(player_slot)) if (game_session != null and game_session.slots.is_active(player_slot)) else (1000 + player_slot)
		var coin_cp := int(purse.coin(player_slot)) if purse != null else 4000
		var cult := settlement_culture(int(slot_locations.get(player_slot, active_settlement_id)))
		agrarian_hub.call(&"join_slot", player_slot, pid, "Slot_%d" % player_slot, maxi(coin_cp, 4000), cult)
	zzt = LoadTrace.zz(zzt, "valley_session.gd ensure_agrarian_hub:2223")
	return agrarian_hub


## Lazy facade over the final 9 Tier-2 M12 court luxury, sanctuary, fauna & civic spectacle simulations (Royal Banquet,
## Textile Sumptuary, Stables & Falconry, Amber & Coral, Alpine Hospice, Thermal Bathhouse, Fauna Ecology,
## Royal Menagerie, Pageant Fireworks — completing 66/66 standalone M12 sim coverage). Persisted in RSCH.
func ensure_court_spectacle_hub(player_slot: int = 0) -> Object:
	var zzt := Time.get_ticks_usec()
	if court_spectacle_hub == null:
		var yr := int(chronicle.call(&"get_year")) if (chronicle != null and chronicle.has_method(&"get_year")) else 100
		court_spectacle_hub = _RealmCourtSpectacleHub.new(world_seed ^ 0x4353, _current_chronicle_tick(), yr)
		var led_cs: ItemLedger = m9_world.item_ledger if m9_world != null else null
		if court_spectacle_hub.has_method(&"attach_world_refs"):
			court_spectacle_hub.call(&"attach_world_refs", chronicle, notice_feed, led_cs, weather_sim)
		var st_cs := ValleyExtendedSave._staged_of(self, "court_spectacle_state")
		if not st_cs.is_empty():
			court_spectacle_hub.call(&"from_dict", st_cs)
			_staged_extended.erase("court_spectacle_state")
	zzt = LoadTrace.zz(zzt, "valley_session.gd ensure_court_spectacle_hub:2240")
	if player_slot >= 0 and player_slot < SaveGame.SHARED_SECTION:
		var pid := int(game_session.slots.person_of(player_slot)) if (game_session != null and game_session.slots.is_active(player_slot)) else (1000 + player_slot)
		var coin_cp := int(purse.coin(player_slot)) if purse != null else 4500
		var cult := settlement_culture(int(slot_locations.get(player_slot, active_settlement_id)))
		court_spectacle_hub.call(&"join_slot", player_slot, pid, "Slot_%d" % player_slot, maxi(coin_cp, 4500), cult)
	zzt = LoadTrace.zz(zzt, "valley_session.gd ensure_court_spectacle_hub:2245")
	return court_spectacle_hub


## Advances all mounted living-world daily simulations deterministically by `days` (M11, M13, Elections, M8 Bank, Astronomy, Ecology, Lairs, Retinue, Institutions).
func advance_world_days(days: int = 1) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var n_days := clampi(days, 1, 365)
	zzt = LoadTrace.zz(zzt, "valley_session.gd advance_world_days:2251")
	var summary := {"days": n_days, "slots_ticked": 0, "bank_defaults": 0}
	# The sky lives these days first: the clock tells of a midnight before its own weather job has run, and the fields
	# got the days before a trip a second time and never the trip's.
	zzt = LoadTrace.zz(zzt, "valley_session.gd advance_world_days:2254")
	if weather_sim != null and _current_chronicle_tick() > weather_sim.current_tick:
		sync_weather_to_world(weather_sim.biome_id, -1, true, true)
	zzt = LoadTrace.zz(zzt, "valley_session.gd advance_world_days:2256")
	var w_state := weather_sim.weather_state if weather_sim != null else "clear"
	zzt = LoadTrace.zz(zzt, "valley_session.gd advance_world_days:2257")
	var w_dict := {
		"weather": w_state,
		"rain": w_state in ["rain", "storm", "thunderstorm"],
		"drought": w_state == "heatwave",
		"frost": w_state in ["snow", "blizzard"],
	}
	zzt = LoadTrace.zz(zzt, "valley_session.gd advance_world_days:2263")
	var slot_list: Array[int] = []
	zzt = LoadTrace.zz(zzt, "valley_session.gd advance_world_days:2264")
	if surfaces != null:
		for sk: Variant in surfaces._players.keys():
			slot_list.append(int(sk))
		slot_list.sort()
	zzt = LoadTrace.zz(zzt, "valley_session.gd advance_world_days:2268")
	if livelihoods != null:
		# Cloud WE: the fields get what fell on them, day by day (a bare true for rain was no water to them: a strip never
		# drank a drop, and the sky of the one midnight stood for all the days).
		var sky: Array[Dictionary] = []
		if weather_sim != null and weather_sim.systems_weather_enabled:
			sky = weather_sim.field_days(home_biome(), n_days)      # (under world.climate that is the climate's own land)
		summary["field_sky"] = sky
		for sl: int in slot_list:
			if livelihoods.has_slot(sl):
				for d_i in n_days:
					livelihoods.advance_slot_day(sl, sky[d_i] if d_i < sky.size() else w_dict)
				summary["slots_ticked"] = int(summary["slots_ticked"]) + 1
	zzt = LoadTrace.zz(zzt, "valley_session.gd advance_world_days:2280")
	if m13_session != null and not m13_session.active_slots().is_empty():
		# Every caller has already moved the Chronicle by these days: M13 only catches up with it. Handing it the
		# Chronicle here ran the world on a second time (each midnight, journey and deed took twice its days).
		m13_session.advance_ticks(maxi(n_days * 1440, _current_chronicle_tick() - m13_session.current_tick))
	zzt = LoadTrace.zz(zzt, "valley_session.gd advance_world_days:2284")
	if election_sim != null:
		election_sim.advance_day(n_days)
	zzt = LoadTrace.zz(zzt, "valley_session.gd advance_world_days:2286")
	if hub_m8 != null and hub_m8.civic != null:
		var br := hub_m8.civic.advance_bank_days(n_days)
		summary["bank_defaults"] = int(br.get("defaults_triggered", 0))
	zzt = LoadTrace.zz(zzt, "valley_session.gd advance_world_days:2289")
	if astronomy_sim != null:
		astronomy_sim.advance_ticks(n_days * 1440, w_state)
	zzt = LoadTrace.zz(zzt, "valley_session.gd advance_world_days:2291")
	if ecology_sim != null:
		ecology_sim.step_days(n_days)
	zzt = LoadTrace.zz(zzt, "valley_session.gd advance_world_days:2293")
	if lair_sim != null:
		lair_sim.step_days(n_days)
	zzt = LoadTrace.zz(zzt, "valley_session.gd advance_world_days:2295")
	if retinue_sim != null:
		for _d in n_days:
			retinue_sim.step_day(-1)
	zzt = LoadTrace.zz(zzt, "valley_session.gd advance_world_days:2298")
	if institutions_hub != null and institutions_hub.has_method(&"advance_days"):
		var led: Object = m9_world.item_ledger if (m9_world != null) else null
		var ir: Variant = institutions_hub.call(&"advance_days", n_days, weather_sim, led)
		if ir is Dictionary:
			summary["institutions_stepped"] = (ir as Dictionary).get("stepped", [])
	zzt = LoadTrace.zz(zzt, "valley_session.gd advance_world_days:2303")
	if enterprise_hub != null and enterprise_hub.has_method(&"advance_days"):
		var led_e: Object = m9_world.item_ledger if (m9_world != null) else null
		var er: Variant = enterprise_hub.call(&"advance_days", n_days, weather_sim, led_e)
		if er is Dictionary:
			summary["enterprises_stepped"] = (er as Dictionary).get("stepped", [])
	zzt = LoadTrace.zz(zzt, "valley_session.gd advance_world_days:2308")
	if civic_martial_hub != null and civic_martial_hub.has_method(&"advance_ticks"):
		var cmr: Variant = civic_martial_hub.call(&"advance_ticks", n_days * 1440)
		if cmr is Dictionary:
			summary["civic_martial_stepped"] = (cmr as Dictionary).get("mounted_ids", [])
	zzt = LoadTrace.zz(zzt, "valley_session.gd advance_world_days:2312")
	if artisans_hub != null and artisans_hub.has_method(&"advance_ticks"):
		var arr: Variant = artisans_hub.call(&"advance_ticks", n_days * 1440)
		if arr is Dictionary:
			summary["artisans_stepped"] = (arr as Dictionary).get("mounted_ids", [])
	zzt = LoadTrace.zz(zzt, "valley_session.gd advance_world_days:2316")
	if agrarian_hub != null and agrarian_hub.has_method(&"advance_ticks"):
		var agr: Variant = agrarian_hub.call(&"advance_ticks", n_days * 1440)
		if agr is Dictionary:
			summary["agrarian_stepped"] = (agr as Dictionary).get("mounted_ids", [])
	zzt = LoadTrace.zz(zzt, "valley_session.gd advance_world_days:2320")
	if court_spectacle_hub != null and court_spectacle_hub.has_method(&"advance_ticks"):
		var csr: Variant = court_spectacle_hub.call(&"advance_ticks", n_days * 1440)
		if csr is Dictionary:
			summary["court_spectacle_stepped"] = (csr as Dictionary).get("mounted_ids", [])
	zzt = LoadTrace.zz(zzt, "valley_session.gd advance_world_days:2324")
	if telemetry != null and telemetry.enabled:
		for sl: int in slot_list:
			telemetry.record_session_tick(sl, n_days * 86400)
	zzt = LoadTrace.zz(zzt, "valley_session.gd advance_world_days:2327")
	_CausalRipples.on_day_advanced(self, n_days, w_state)
	zzt = LoadTrace.zz(zzt, "valley_session.gd advance_world_days:2328")
	var after_ch := SiteAfterLive.on_days(self)   # cloud DB life after: cleared places change hands over the days
	zzt = LoadTrace.zz(zzt, "valley_session.gd advance_world_days:2329")
	if not after_ch.is_empty():
		summary["site_after"] = after_ch
	zzt = LoadTrace.zz(zzt, "valley_session.gd advance_world_days:2331")
	reconcile_purses()
	zzt = LoadTrace.zz(zzt, "valley_session.gd advance_world_days:2332")
	return summary


## P5: the Council page's notables and political verbs (NotablesV2Sim seeded from the live Chronicle; the verbs
## gated by the slot's ledger rank, rank verb council_seat). Built on first use; saved through ValleyPeopleSave's
## valley_politics (NOTB: the shared notables and lobby tallies, each slot's political ledger), applied when built.
func _ensure_hub_politics(player_slot: int, display_name: String, home: int) -> void:
	var zzt := Time.get_ticks_usec()
	if hub_notables == null:
		hub_notables = NotablesV2Sim.new(world_seed, notice_feed)
		_JourneyKnobs.apply_notables(hub_notables, _JourneyKnobs.overrides_of(self))
		var hn_ov := _JourneyKnobs.overrides_of(self)
		if not hn_ov.is_empty() and hub_notables.has_method(&"apply_knobs"):
			hub_notables.call(&"apply_knobs", hn_ov)
		var sr := hub_notables.seed_from_chronicle(chronicle, 48)
		if not bool(sr.get("ok", false)):
			hub_notables = null
			return
		var rv := ValleyRankVerbs.of(self)
		hub_political = RankGatedPoliticalActions.new(hub_notables, notice_feed, Callable(rv, &"gate") if rv != null else Callable())
		var perr := ValleyPeopleSave.apply_politics(self)  # a loaded journey's Council politics
		if perr != "":
			push_warning("ValleySession: %s" % perr)
	zzt = LoadTrace.zz(zzt, "valley_session.gd _ensure_hub_politics:2354")
	if hub_political != null and not hub_political.slot_ledgers.has(player_slot):
		var realm := 0
		for s_v: Variant in chronicle.call(&"get_settlements"):
			if int((s_v as Dictionary).get("id", 0)) == home:
				realm = int((s_v as Dictionary).get("owner", 0))
		if not hub_notables.realms.has(realm):
			var rk := hub_notables.realms.keys()
			rk.sort()
			realm = int(rk[0]) if not rk.is_empty() else 0
		var sid := home if hub_notables.settlements.has(home) else 0
		if sid == 0:
			var sk := hub_notables.settlements.keys()
			sk.sort()
			sid = int(sk[0]) if not sk.is_empty() else 0
		if realm != 0 and sid != 0:
			hub_political.join_slot(player_slot, display_name, realm, sid, maxi(0, purse.coin(player_slot)) if purse != null else 150)


## P5: LivingClock.day_rolled -> the ledger's daily refresh from the Chronicle (ValleyRankVerbs) and the estates'
## days (ValleyManor). Resolves the subsystems at call time, so a rebuilt session is followed.
## Time-sliced: with a clock in the scene tree the day's work is a queue of resumable steps (ValleyRankVerbs.day_step,
## then ValleyManor.day_step) run on the following frames, P5_DAY_FRAME_BUDGET_USEC of work a frame (pump_p5_day);
## the results are those of the one-shot on_day calls. Without a tree (headless tools) it runs at once.
func bind_p5_clock(clock: Object) -> void:
	var zzt := Time.get_ticks_usec()
	if clock != null and clock.has_signal(&"day_rolled") and not clock.is_connected(&"day_rolled", _on_p5_day):
		clock.connect(&"day_rolled", _on_p5_day)
	zzt = LoadTrace.zz(zzt, "valley_session.gd bind_p5_clock:2380")
	_p5_clock = weakref(clock) if clock != null else null


## Work a frame for the sliced P5 day (the per-job aim is 8 ms a frame; a step is started only while the frame's
## work so far plus the longest step seen in this job stays under it).
const P5_DAY_FRAME_BUDGET_USEC := 4000

var _p5_clock: WeakRef = null
var _p5_jobs: Array = []                 # [{obj: ValleyRankVerbs | ValleyManor, job: Dictionary}], in order
var _p5_tree: SceneTree = null           # the tree whose process_frame pumps the queue (connected while it runs)
var p5_frame_last_usec := 0              # the P5 day's work in the last frame it ran
var p5_frame_max_usec := 0               # the most P5 day work any one frame did
var p5_frames := 0                       # frames the P5 day queue has run on


func _on_p5_day(day_start: int, days: int) -> void:
	var zzt := Time.get_ticks_usec()
	flush_p5_day()                       # a day still in its slices finishes first: days land in order
	zzt = LoadTrace.zz(zzt, "valley_session.gd _on_p5_day:2397")
	advance_world_days(days)
	zzt = LoadTrace.zz(zzt, "valley_session.gd _on_p5_day:2398")
	var rv := ValleyRankVerbs.of(self)
	zzt = LoadTrace.zz(zzt, "valley_session.gd _on_p5_day:2399")
	if rv != null:
		_p5_jobs.append({"obj": rv, "job": rv.day_begin(day_start, days)})
	zzt = LoadTrace.zz(zzt, "valley_session.gd _on_p5_day:2401")
	var mn := ValleyManor.of(self)
	zzt = LoadTrace.zz(zzt, "valley_session.gd _on_p5_day:2402")
	if mn != null:
		_p5_jobs.append({"obj": mn, "job": mn.day_begin(day_start, days)})
	zzt = LoadTrace.zz(zzt, "valley_session.gd _on_p5_day:2404")
	var clock: Object = _p5_clock.get_ref() if _p5_clock != null else null
	zzt = LoadTrace.zz(zzt, "valley_session.gd _on_p5_day:2405")
	var tree: SceneTree = (clock as Node).get_tree() if clock is Node and (clock as Node).is_inside_tree() else null
	zzt = LoadTrace.zz(zzt, "valley_session.gd _on_p5_day:2406")
	if tree == null:
		flush_p5_day()
		return
	zzt = LoadTrace.zz(zzt, "valley_session.gd _on_p5_day:2409")
	_p5_tree = tree
	zzt = LoadTrace.zz(zzt, "valley_session.gd _on_p5_day:2410")
	if not tree.process_frame.is_connected(_p5_frame):
		tree.process_frame.connect(_p5_frame)


func _p5_frame() -> void:
	var zzt := Time.get_ticks_usec()
	var clock: Object = _p5_clock.get_ref() if _p5_clock != null else null
	zzt = LoadTrace.zz(zzt, "valley_session.gd _p5_frame:2416")
	if clock is LivingClock and (clock as LivingClock).passing():
		return                             # hours passing behind a card: the day's work follows them, as in one go
	zzt = LoadTrace.zz(zzt, "valley_session.gd _p5_frame:2418")
	pump_p5_day(P5_DAY_FRAME_BUDGET_USEC)


## Runs queued P5 day steps for up to `budget_usec` of work (at least one step). True when the queue is empty.
func pump_p5_day(budget_usec: int = P5_DAY_FRAME_BUDGET_USEC) -> bool:
	var zzt := Time.get_ticks_usec()
	var t0 := Time.get_ticks_usec()
	zzt = LoadTrace.zz(zzt, "valley_session.gd pump_p5_day:2424")
	var longest := 0
	zzt = LoadTrace.zz(zzt, "valley_session.gd pump_p5_day:2425")
	while not _p5_jobs.is_empty():
		var e: Dictionary = _p5_jobs[0]
		var obj: Object = e["obj"]
		var job: Dictionary = e["job"]
		var ts := Time.get_ticks_usec()
		var done: bool = obj.call(&"day_step", job)
		longest = maxi(longest, Time.get_ticks_usec() - ts)
		if done:
			_p5_jobs.pop_front()
		var spent := Time.get_ticks_usec() - t0
		if spent + maxi(longest, int(job.get("max_step_usec", 0))) > budget_usec:
			break
	zzt = LoadTrace.zz(zzt, "valley_session.gd pump_p5_day:2437")
	var used := Time.get_ticks_usec() - t0
	zzt = LoadTrace.zz(zzt, "valley_session.gd pump_p5_day:2438")
	p5_frame_last_usec = used
	zzt = LoadTrace.zz(zzt, "valley_session.gd pump_p5_day:2439")
	p5_frame_max_usec = maxi(p5_frame_max_usec, used)
	zzt = LoadTrace.zz(zzt, "valley_session.gd pump_p5_day:2440")
	p5_frames += 1
	zzt = LoadTrace.zz(zzt, "valley_session.gd pump_p5_day:2441")
	if _p5_jobs.is_empty():
		_p5_stop_pump()
		return true
	zzt = LoadTrace.zz(zzt, "valley_session.gd pump_p5_day:2444")
	return false


## Runs the queued P5 day to the end now (a save, a new day, a test). True when anything ran.
func flush_p5_day() -> bool:
	var zzt := Time.get_ticks_usec()
	var ran := not _p5_jobs.is_empty()
	zzt = LoadTrace.zz(zzt, "valley_session.gd flush_p5_day:2450")
	while not _p5_jobs.is_empty():
		var e: Dictionary = _p5_jobs[0]
		if (e["obj"] as Object).call(&"day_step", e["job"]):
			_p5_jobs.pop_front()
	zzt = LoadTrace.zz(zzt, "valley_session.gd flush_p5_day:2454")
	_p5_stop_pump()
	zzt = LoadTrace.zz(zzt, "valley_session.gd flush_p5_day:2455")
	return ran


func p5_day_pending() -> bool:
	var zzt := Time.get_ticks_usec()
	return not _p5_jobs.is_empty()


func _p5_stop_pump() -> void:
	var zzt := Time.get_ticks_usec()
	if _p5_tree != null and is_instance_valid(_p5_tree) and _p5_tree.process_frame.is_connected(_p5_frame):
		_p5_tree.process_frame.disconnect(_p5_frame)
	zzt = LoadTrace.zz(zzt, "valley_session.gd _p5_stop_pump:2465")
	_p5_tree = null


## P5 leader verbs: the session's DirectiveDesk (per-slot options and issue(); chronicle/src/players.cpp rules).
func directive_desk() -> DirectiveDesk:
	var zzt := Time.get_ticks_usec()
	if _directive_desk == null:
		_directive_desk = DirectiveDesk.new(self)
	zzt = LoadTrace.zz(zzt, "valley_session.gd directive_desk:2472")
	return _directive_desk


## Plots against a ruler (SIM_CONTRACT §20.12): the session's PlotDesk (per-slot options, odds and issue()).
func plot_desk() -> PlotDesk:
	var zzt := Time.get_ticks_usec()
	if _plot_desk == null:
		_plot_desk = PlotDesk.new(self)
	zzt = LoadTrace.zz(zzt, "valley_session.gd plot_desk:2479")
	return _plot_desk


## Submits ANY authoritative SIM-route verb (crafting, property, faction rank/council/directive,
## livelihoods/needs, M8 siege/banking, maritime/shipyard, or market) through `game_session.bus`
## strictly for `player_slot`, flushes deterministically, and returns the unified receipt.
func submit_sim_command(player_slot: int, op: StringName, args: Dictionary = {}) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if chronicle == null or not game_session.is_chronicle_ready():
		return {"ok": false, "error": "Session not booted"}
	zzt = LoadTrace.zz(zzt, "valley_session.gd submit_sim_command:2488")
	if not surfaces.has_player(player_slot) or not game_session.slots.is_active(player_slot):
		return {"ok": false, "error": "Player slot %d is not active" % player_slot}
	zzt = LoadTrace.zz(zzt, "valley_session.gd submit_sim_command:2490")
	if sim_router == null:
		sim_router = _SimRouter.new(self)
	zzt = LoadTrace.zz(zzt, "valley_session.gd submit_sim_command:2492")
	var actor_id := int(game_session.slots.person_of(player_slot))
	zzt = LoadTrace.zz(zzt, "valley_session.gd submit_sim_command:2493")
	if not game_session.bus.has_actor(actor_id) and sim_router.has_method(&"on_bus_bubble_command"):
		game_session.bus.register_actor(actor_id, sim_router.on_bus_bubble_command)
	zzt = LoadTrace.zz(zzt, "valley_session.gd submit_sim_command:2495")
	var next_seq := int(game_session.slots.row(player_slot).get("last_client_seq", 0)) + 1
	zzt = LoadTrace.zz(zzt, "valley_session.gd submit_sim_command:2496")
	var cmd := GameCommand.make(actor_id, op, args, player_slot, next_seq)
	zzt = LoadTrace.zz(zzt, "valley_session.gd submit_sim_command:2497")
	game_session.bus.arrival = surfaces.tick
	zzt = LoadTrace.zz(zzt, "valley_session.gd submit_sim_command:2498")
	var sub_err := game_session.bus.submit(cmd)
	zzt = LoadTrace.zz(zzt, "valley_session.gd submit_sim_command:2499")
	if sub_err != "":
		return {"ok": false, "error": sub_err, "op": String(op), "slot": player_slot}
	zzt = LoadTrace.zz(zzt, "valley_session.gd submit_sim_command:2501")
	game_session.bus.flush()
	zzt = LoadTrace.zz(zzt, "valley_session.gd submit_sim_command:2502")
	if purse != null:
		purse.reconcile(player_slot)
	zzt = LoadTrace.zz(zzt, "valley_session.gd submit_sim_command:2504")
	var res := sim_router.last_result(player_slot)
	zzt = LoadTrace.zz(zzt, "valley_session.gd submit_sim_command:2505")
	return {
		"ok": bool(res.get("ok", false)),
		"error": String(res.get("error", res.get("reason", ""))),
		"op": String(op),
		"slot": player_slot,
		"result": res,
		"coin": purse.coin(player_slot) if purse != null else surfaces.coin_of(player_slot),
	}


## Accepts a materialized quest for `player_slot` strictly via canonical CommandBus (`&"accept_quest"`).
func accept_quest_via_bus(player_slot: int, quest_id: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if chronicle == null or not game_session.is_chronicle_ready():
		return {"ok": false, "error": "Session not booted"}
	zzt = LoadTrace.zz(zzt, "valley_session.gd accept_quest_via_bus:2519")
	if not surfaces.has_player(player_slot) or not game_session.slots.is_active(player_slot):
		return {"ok": false, "error": "Player slot %d is not active" % player_slot}
	zzt = LoadTrace.zz(zzt, "valley_session.gd accept_quest_via_bus:2521")
	var actor_id := int(game_session.slots.person_of(player_slot))
	zzt = LoadTrace.zz(zzt, "valley_session.gd accept_quest_via_bus:2522")
	if not game_session.bus.has_actor(actor_id) and sim_router.has_method(&"on_bus_bubble_command"):
		game_session.bus.register_actor(actor_id, sim_router.on_bus_bubble_command)
	zzt = LoadTrace.zz(zzt, "valley_session.gd accept_quest_via_bus:2524")
	var next_seq := int(game_session.slots.row(player_slot).get("last_client_seq", 0)) + 1
	zzt = LoadTrace.zz(zzt, "valley_session.gd accept_quest_via_bus:2525")
	var cmd := _QuestDirector.make_accept_quest_command(actor_id, player_slot, quest_id, next_seq)
	zzt = LoadTrace.zz(zzt, "valley_session.gd accept_quest_via_bus:2526")
	game_session.bus.arrival = surfaces.tick
	zzt = LoadTrace.zz(zzt, "valley_session.gd accept_quest_via_bus:2527")
	var sub_err := game_session.bus.submit(cmd)
	zzt = LoadTrace.zz(zzt, "valley_session.gd accept_quest_via_bus:2528")
	if sub_err != "":
		return {"ok": false, "error": sub_err, "slot": player_slot, "quest_id": quest_id}
	zzt = LoadTrace.zz(zzt, "valley_session.gd accept_quest_via_bus:2530")
	game_session.bus.flush()
	zzt = LoadTrace.zz(zzt, "valley_session.gd accept_quest_via_bus:2531")
	return quest_director.get_last_command_result(player_slot)


func settlement_name(settlement_id: int = 0) -> String:
	var zzt := Time.get_ticks_usec()
	var sid := settlement_id if settlement_id != 0 else active_settlement_id
	zzt = LoadTrace.zz(zzt, "valley_session.gd settlement_name:2536")
	var h := valley_map.hamlet_by_settlement(sid)
	zzt = LoadTrace.zz(zzt, "valley_session.gd settlement_name:2537")
	if not h.is_empty():
		return String(h["name"])
	zzt = LoadTrace.zz(zzt, "valley_session.gd settlement_name:2539")
	if chronicle != null:
		for s in chronicle.call(&"get_settlements"):
			if s is Dictionary and int((s as Dictionary)["id"]) == sid:
				return ChronicleFormat.tell_twin(String((s as Dictionary).get("name", "Valley")))
	zzt = LoadTrace.zz(zzt, "valley_session.gd settlement_name:2543")
	return "Valley"


## What the Chronicle and the ledger call it, for records (an item's origin); players read `settlement_name`.
func recorded_name(settlement_id: int = 0) -> String:
	var zzt := Time.get_ticks_usec()
	var sid := settlement_id if settlement_id != 0 else active_settlement_id
	zzt = LoadTrace.zz(zzt, "valley_session.gd recorded_name:2549")
	return String(valley_map.hamlet_by_settlement(sid).get("recorded_name", settlement_name(sid)))


func settlement_culture(settlement_id: int = 0) -> String:
	var zzt := Time.get_ticks_usec()
	var sid := settlement_id if settlement_id != 0 else active_settlement_id
	zzt = LoadTrace.zz(zzt, "valley_session.gd settlement_culture:2554")
	var h := valley_map.hamlet_by_settlement(sid)
	zzt = LoadTrace.zz(zzt, "valley_session.gd settlement_culture:2555")
	if not h.is_empty():
		return String(h.get("culture", "hearthfolk"))
	zzt = LoadTrace.zz(zzt, "valley_session.gd settlement_culture:2557")
	return "hearthfolk"


func get_structure_state(settlement_id: int = 0) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var sid := settlement_id if settlement_id != 0 else active_settlement_id
	zzt = LoadTrace.zz(zzt, "valley_session.gd get_structure_state:2562")
	if not structure_states.has(sid):
		structure_states[sid] = _default_structure_state()
	zzt = LoadTrace.zz(zzt, "valley_session.gd get_structure_state:2564")
	return structure_states[sid]


## Moves a player slot's active settlement focus and drains any queued arrival notices for that settlement.
func arrive_at_settlement(player_slot: int, settlement_id: int) -> Array[Dictionary]:
	var zzt := Time.get_ticks_usec()
	if settlement_id == 0:
		return []
	zzt = LoadTrace.zz(zzt, "valley_session.gd arrive_at_settlement:2571")
	slot_locations[player_slot] = settlement_id
	zzt = LoadTrace.zz(zzt, "valley_session.gd arrive_at_settlement:2572")
	if notice_feed != null and notice_feed.has_slot(player_slot):
		return notice_feed.pop_arrival_digest(player_slot, settlement_id)
	zzt = LoadTrace.zz(zzt, "valley_session.gd arrive_at_settlement:2574")
	return []


## Synchronizes ValleyMap, QuestDirector, and ValleySurfaces market prices strictly from `chronicle.view()`.
func sync_all() -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if chronicle == null or not game_session.is_chronicle_ready():
		return {}
	zzt = LoadTrace.zz(zzt, "valley_session.gd sync_all:2581")
	valley_map.sync_from_chronicle(chronicle, structure_states)
	# Quests closed on earlier syncs are not rebuilt (QuestDirector.skip_settled_closed, as the living clock and the
	# deeds already sync): the walked valley's soak (docs/WORLD_VITALITY.md section P2) measured this call growing with
	# the journey's closed quests, 0.3 s on the first day to over a second a call within a year (travel, deeds, sleep).
	zzt = LoadTrace.zz(zzt, "valley_session.gd sync_all:2585")
	var was_skip := quest_director.skip_settled_closed
	zzt = LoadTrace.zz(zzt, "valley_session.gd sync_all:2586")
	quest_director.skip_settled_closed = true
	zzt = LoadTrace.zz(zzt, "valley_session.gd sync_all:2587")
	var q_sync := quest_director.sync(chronicle, quest_log, 0)
	zzt = LoadTrace.zz(zzt, "valley_session.gd sync_all:2588")
	quest_director.skip_settled_closed = was_skip
	zzt = LoadTrace.zz(zzt, "valley_session.gd sync_all:2589")
	_sync_market_prices_from_chronicle(active_settlement_id)
	zzt = LoadTrace.zz(zzt, "valley_session.gd sync_all:2590")
	if quest_board != null:
		quest_board.on_sync(q_sync)
	zzt = LoadTrace.zz(zzt, "valley_session.gd sync_all:2592")
	if deeds != null:
		deeds.sync()
	zzt = LoadTrace.zz(zzt, "valley_session.gd sync_all:2594")
	return q_sync


## The hero has walked into another settlement: everything that hangs on that place is brought up to the Chronicle's minute, its
## quests (worded, escalated, closed), the map, its prices, the board and the deeds. sync_all does the same for every settlement of
## the realm, 700 quests: 2 to 3 s in one frame at a town's gate. The others' come with the living clock's day (LivingClock,
## a few settlements a frame).
func sync_place() -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if chronicle == null or not game_session.is_chronicle_ready():
		return {}
	zzt = LoadTrace.zz(zzt, "valley_session.gd sync_place:2604")
	valley_map.sync_from_chronicle(chronicle, structure_states)
	zzt = LoadTrace.zz(zzt, "valley_session.gd sync_place:2605")
	var was := quest_director.skip_settled_closed
	zzt = LoadTrace.zz(zzt, "valley_session.gd sync_place:2606")
	quest_director.skip_settled_closed = true           # a quest that closed before today is as it was
	zzt = LoadTrace.zz(zzt, "valley_session.gd sync_place:2607")
	var q_sync := quest_director.sync(chronicle, quest_log, active_settlement_id)
	zzt = LoadTrace.zz(zzt, "valley_session.gd sync_place:2608")
	quest_director.skip_settled_closed = was
	zzt = LoadTrace.zz(zzt, "valley_session.gd sync_place:2609")
	_sync_market_prices_from_chronicle(active_settlement_id)
	zzt = LoadTrace.zz(zzt, "valley_session.gd sync_place:2610")
	if quest_board != null:
		quest_board.on_sync(q_sync)
	zzt = LoadTrace.zz(zzt, "valley_session.gd sync_place:2612")
	if deeds != null:
		deeds.sync()
	zzt = LoadTrace.zz(zzt, "valley_session.gd sync_place:2614")
	return q_sync


func _sync_market_prices_from_chronicle(settlement_id: int) -> void:
	var zzt := Time.get_ticks_usec()
	if chronicle == null:
		return
	zzt = LoadTrace.zz(zzt, "valley_session.gd _sync_market_prices_from_chronicle:2620")
	var board: Dictionary = chronicle.call(&"view").call(&"prices", settlement_id)
	zzt = LoadTrace.zz(zzt, "valley_session.gd _sync_market_prices_from_chronicle:2621")
	for g in board.get("goods", []):
		if not (g is Dictionary):
			continue
		var gd: Dictionary = g
		var tid := StringName(String(gd.get("theme_id", gd.get("core_token", ""))))
		if not ValleySurfaces.BASE_PRICES.has(tid):
			continue
		var ratio := clampf(float(gd.get("index_ratio", 1.0)), 0.25, 4.0)
		var mult_bp := clampi(int(round(ratio * float(ValleySurfaces.BP))), ValleySurfaces.MIN_PRICE_MULT_BP, ValleySurfaces.MAX_PRICE_MULT_BP)
		surfaces.market.price_mult_bp[tid] = mult_bp
		var st_units := clampi(int(round(float(gd.get("stock", 40.0)) / 50.0)), 4, 250)
		surfaces.market.stock[tid] = st_units
	zzt = LoadTrace.zz(zzt, "valley_session.gd _sync_market_prices_from_chronicle:2633")
	var law_book := RealmLawBook.of(self)
	zzt = LoadTrace.zz(zzt, "valley_session.gd _sync_market_prices_from_chronicle:2634")
	if law_book != null and settlement_id == active_settlement_id:
		law_book.apply_market(surfaces.market)  # cloud U laws: an open market or a guild charter
	zzt = LoadTrace.zz(zzt, "valley_session.gd _sync_market_prices_from_chronicle:2636")
	ValleySiege.apply_market(self)  # a siege of the walked town: dearer food, thinner stock, a shut stall
	zzt = LoadTrace.zz(zzt, "valley_session.gd _sync_market_prices_from_chronicle:2637")
	TownMatters.apply_market(self)  # cloud MQ: how the town's last quarrels ended, in its prices
	zzt = LoadTrace.zz(zzt, "valley_session.gd _sync_market_prices_from_chronicle:2638")
	ValleyStories.apply_market(self)  # cloud MQ: what the great stories' endings left in the town's prices
	zzt = LoadTrace.zz(zzt, "valley_session.gd _sync_market_prices_from_chronicle:2639")
	ValleyVillains.apply_market(self, settlement_id)   # cloud PR: a guild master who has bought up a trade
	zzt = LoadTrace.zz(zzt, "valley_session.gd _sync_market_prices_from_chronicle:2640")
	DbBossRegion.apply_market(self, settlement_id)   # cloud DB: a dragon over the town: dearer food (bounded)


## Live 8-good Chronicle Price Board + Shop buy/sell prices for `settlement_id`.
func price_board(settlement_id: int = 0) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var sid := settlement_id if settlement_id != 0 else active_settlement_id
	zzt = LoadTrace.zz(zzt, "valley_session.gd price_board:2646")
	if chronicle == null:
		return {}
	zzt = LoadTrace.zz(zzt, "valley_session.gd price_board:2648")
	var raw: Dictionary = chronicle.call(&"view").call(&"prices", sid)
	zzt = LoadTrace.zz(zzt, "valley_session.gd price_board:2649")
	var rows: Array[Dictionary] = []
	zzt = LoadTrace.zz(zzt, "valley_session.gd price_board:2650")
	for g in raw.get("goods", []):
		if not (g is Dictionary):
			continue
		var gd: Dictionary = g
		var tid := String(gd.get("theme_id", gd.get("core_token", "good")))
		var gsn := StringName(tid)
		var ratio := LandWorth.place_ratio(self, sid, tid, float(gd.get("index_ratio", 1.0)))   # cloud CT: a country place by its land
		var base_cp := int(ValleySurfaces.BASE_PRICES.get(gsn, 12))
		var mult_bp := clampi(int(round(ratio * float(ValleySurfaces.BP))), ValleySurfaces.MIN_PRICE_MULT_BP, ValleySurfaces.MAX_PRICE_MULT_BP)
		var shop_buy := maxi(1, (base_cp * mult_bp) / ValleySurfaces.BP)
		var shop_sell := maxi(1, (base_cp * mult_bp * (surfaces.sell_ratio_bp if surfaces != null else ValleySurfaces.SELL_RATIO_BP)) / (ValleySurfaces.BP * ValleySurfaces.BP))
		rows.append({
			"theme_id": tid,
			"label": ValleySurfaces.display_name(gsn),
			"price": float(gd.get("price", 1.0)),
			"base": float(gd.get("base", 1.0)),
			"index_ratio": ratio,
			"band": LandWorth.band(ratio) if place_lands.has(sid) else String(gd.get("band", "fair")),
			"stock": float(gd.get("stock", 0.0)),
			"demand": float(gd.get("demand", 0.0)),
			"shop_buy_cp": shop_buy,
			"shop_sell_cp": shop_sell,
		})
	zzt = LoadTrace.zz(zzt, "valley_session.gd price_board:2673")
	return {
		"settlement_id": sid,
		"settlement_name": settlement_name(sid),
		"tick": int(chronicle.call(&"get_tick")),
		"date": String(chronicle.call(&"get_date")),
		"price_band": str(raw.get("price_band", "fair")),
		"goods": rows,
	}


func prices_hash(settlement_id: int = 0) -> String:
	var zzt := Time.get_ticks_usec()
	var pb := price_board(settlement_id)
	zzt = LoadTrace.zz(zzt, "valley_session.gd prices_hash:2685")
	var parts: PackedStringArray = []
	zzt = LoadTrace.zz(zzt, "valley_session.gd prices_hash:2686")
	for r: Dictionary in pb.get("goods", []):
		parts.append("%s:%.3f:%s:%d/%d" % [
			String(r["theme_id"]), float(r["price"]), String(r["band"]),
			int(r["shop_buy_cp"]), int(r["shop_sell_cp"]),
		])
	zzt = LoadTrace.zz(zzt, "valley_session.gd prices_hash:2691")
	return "|".join(parts).sha256_text()


## Executes one of the signature M4 player deeds through Chronicle's P0 journaled pipeline,
## advances `advance_days` (default 3 days so consequences ripple within 1-3 sessions), and syncs ALL 4 surfaces + NoticeFeed.
func perform_deed(player_slot: int, deed_kind: String, opts: Dictionary = {}) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if chronicle == null or not game_session.is_chronicle_ready():
		return {"ok": false, "error": "Session not booted"}
	zzt = LoadTrace.zz(zzt, "valley_session.gd perform_deed:2699")
	var sid := int(opts.get("settlement_id", slot_locations.get(player_slot, active_settlement_id)))
	zzt = LoadTrace.zz(zzt, "valley_session.gd perform_deed:2700")
	if sid == 0:
		sid = active_settlement_id
	zzt = LoadTrace.zz(zzt, "valley_session.gd perform_deed:2702")
	var days := int(opts.get("advance_days", 3))
	zzt = LoadTrace.zz(zzt, "valley_session.gd perform_deed:2703")
	var ev_before := int(chronicle.call(&"event_count"))
	zzt = LoadTrace.zz(zzt, "valley_session.gd perform_deed:2704")
	var hash_before := String(chronicle.call(&"state_hash"))
	zzt = LoadTrace.zz(zzt, "valley_session.gd perform_deed:2705")
	var pb_before := price_board(sid)
	zzt = LoadTrace.zz(zzt, "valley_session.gd perform_deed:2706")
	var map_before := valley_map.map_state_hash()

	zzt = LoadTrace.zz(zzt, "valley_session.gd perform_deed:2708")
	var res := {"ok": false, "error": "Unknown deed: " + deed_kind}
	# Structure state is mutated ONLY after Chronicle accepts the deed.
	zzt = LoadTrace.zz(zzt, "valley_session.gd perform_deed:2710")
	match deed_kind:
		"burn_granary":
			var pct := int(opts.get("pct", 90))
			res = quest_director.deed_burn_building(chronicle, player_slot, sid, "grain", pct, 0, quest_log)
			if bool(res.get("ok", false)):
				var st := get_structure_state(sid)
				st["granary_burned"] = true
				st["granary_condition"] = 0
				st["granary_resupplied"] = false
				st["burn_tick"] = int(chronicle.call(&"get_tick"))
		"deliver_grain":
			var amt := int(opts.get("amount", 4000))
			res = quest_director.deed_deliver_goods(chronicle, player_slot, sid, "grain", amt, quest_log)
			if bool(res.get("ok", false)):
				var st := get_structure_state(sid)
				st["granary_resupplied"] = true
				if bool(st.get("granary_burned", false)):
					st["granary_condition"] = 55
		"kill_bandit_captain":
			var target_id := int(opts.get("target_id", 0))
			res = quest_director.deed_kill_bandit_captain(chronicle, player_slot, sid, target_id, quest_log)
			if bool(res.get("ok", false)):
				get_structure_state(sid)["bandits_cleared"] = true
		"clear_lair":
			res = quest_director.deed_clear_lair(chronicle, player_slot, sid, quest_log)
		"raid_caravan":
			var cid := int(opts.get("caravan_id", _pick_active_caravan_id()))
			var csnap: Dictionary = chronicle.call(&"view").call(&"party", cid) if cid != 0 else {}
			if cid == 0 or csnap.is_empty():
				res = {"ok": false, "error": "No in-transit caravan available to raid"}
			else:
				var cdest := int(csnap.get("destination", sid))
				res = quest_director.deed_raid_caravan(chronicle, player_slot, cid, "grain", quest_log)
				if bool(res.get("ok", false)):
					if cdest != 0:
						get_structure_state(cdest)["caravan_raided"] = true
					get_structure_state(sid)["caravan_raided"] = true
		"escort_caravan":
			var cid := int(opts.get("caravan_id", _pick_active_caravan_id()))
			if cid == 0 or (chronicle.call(&"view").call(&"party", cid) as Dictionary).is_empty():
				res = {"ok": false, "error": "No in-transit caravan available to escort"}
			else:
				res = quest_director.deed_escort_caravan(chronicle, player_slot, cid, quest_log)
				if bool(res.get("ok", false)):
					get_structure_state(sid)["caravan_escorted"] = true
		"settle_debt":                                       # cloud MQ pleas: a debt, a feud, somebody missing (ValleyPleas)
			res = quest_director.deed_settle_debt(chronicle, player_slot, sid, int(opts.get("sit_id", 0)), quest_log)
		"mediate_feud":
			res = quest_director.deed_mediate_feud(chronicle, player_slot, sid, int(opts.get("sit_id", 0)), quest_log)
		"rescue_missing":
			res = quest_director.deed_rescue_missing(chronicle, player_slot, sid, int(opts.get("sit_id", 0)), quest_log)
		"none":
			res = {"ok": true, "action": "NONE"}

	zzt = LoadTrace.zz(zzt, "valley_session.gd perform_deed:2764")
	if not bool(res.get("ok", false)):
		return res

	zzt = LoadTrace.zz(zzt, "valley_session.gd perform_deed:2767")
	if days > 0:
		chronicle.call(&"advance_days", days)
		advance_world_days(days)
	zzt = LoadTrace.zz(zzt, "valley_session.gd perform_deed:2770")
	sync_all()

	# Gather newly emitted Worldline events & why() causal chains.
	zzt = LoadTrace.zz(zzt, "valley_session.gd perform_deed:2773")
	var view: Object = chronicle.call(&"view")
	zzt = LoadTrace.zz(zzt, "valley_session.gd perform_deed:2774")
	var new_events: Array = chronicle.call(&"events_since", ev_before, 0.0, false)
	zzt = LoadTrace.zz(zzt, "valley_session.gd perform_deed:2775")
	var wl_events: Array[Dictionary] = []
	zzt = LoadTrace.zz(zzt, "valley_session.gd perform_deed:2776")
	for ev_v in new_events:
		if not (ev_v is Dictionary):
			continue
		var ev: Dictionary = ev_v
		var eid := int(ev.get("id", 0))
		if bool(view.call(&"worldline", eid)):
			var why_txt: Array = view.call(&"why", eid)
			var why_ev: Array = view.call(&"why_events", eid)
			wl_events.append({
				"id": eid,
				"tick": int(ev.get("tick", 0)),
				"place": int(ev.get("place", 0)),
				"text": String(_ChronicleFormat.parse_event_line(String(ev.get("text", "")), int(ev.get("tick", 0))).get("body", String(ev.get("text", "")))),
				"why": why_txt,
				"why_depth": why_ev.size(),
			})

	# Record deed into acting player's isolated journal, map pin, rumors, and NoticeFeed (never touching other slots!).
	zzt = LoadTrace.zz(zzt, "valley_session.gd perform_deed:2794")
	var pb_after := price_board(sid)
	zzt = LoadTrace.zz(zzt, "valley_session.gd perform_deed:2795")
	if deed_kind != "none" and surfaces.has_player(player_slot):
		var sname := settlement_name(sid)
		var title_map := {
			"burn_granary": "Granary Put to the Torch",
			"deliver_grain": "Grain Relief Delivered",
			"kill_bandit_captain": "Bandit Captain Slain",
			"clear_lair": ScreenWords.w("valley.session.the_den_is_empty"),
			"raid_caravan": "Valley Caravan Raided",
			"escort_caravan": "Caravan Escorted Safely",
			"settle_debt": ScreenWords.w("valley.session.a_debt_settled"),
			"mediate_feud": ScreenWords.w("valley.session.a_feud_ended"),
			"rescue_missing": ScreenWords.w("valley.session.brought_home"),
		}
		var body_map := {
			"burn_granary": "Fire consumed the tithe granary at %s; grain prices surged across the square." % sname,
			"deliver_grain": "Delivered sacks of grain into %s, easing hunger and steadying market prices." % sname,
			"kill_bandit_captain": "Cleared the raider leader menacing %s and restored safety to the road." % sname,
			"clear_lair": ScreenWords.w("valley.session.the_beasts_that_hunted_round", {"town": sname}),
			"raid_caravan": "Plundered a valley trade caravan on the road; merchants brace for shortages.",
			"escort_caravan": "Saw a trade caravan safely through to market in %s." % sname,
			"settle_debt": ScreenWords.w("valley.session.a_debt_between_two_people_is", {"town": sname}),
			"mediate_feud": ScreenWords.w("valley.session.two_houses_made_peace_at_your", {"town": sname}),
			"rescue_missing": ScreenWords.w("valley.session.somebody_missing_is_home_again", {"town": sname}),
		}
		surfaces.submit(player_slot, &"add_journal", {
			kind = &"deed",
			title = String(title_map.get(deed_kind, deed_kind)),
			body = String(body_map.get(deed_kind, "")),
		})
		surfaces.submit(player_slot, &"add_map_pin", {
			pos = SettlementReasons.pin_pos(self, sid, Vector2i(int(valley_map.hamlet_by_settlement(sid).get("index", 0)), deed_history.size() + 1)),  # B1: region on, the settlement's place
			label = String(title_map.get(deed_kind, deed_kind)),
			confidence = 100,
		})
		surfaces.flush()
		quest_log.record_rumor(player_slot, {
			"text": String(body_map.get(deed_kind, "")),
			"tick": int(chronicle.call(&"get_tick")),
			"settlement_id": sid,
			"kind": "deed",
		})
		# Surface world consequence event into NoticeFeed for the acting slot (with real worldline event_id when present).
		if notice_feed != null and notice_feed.has_slot(player_slot):
			var now_tick := int(chronicle.call(&"get_tick"))
			var lead_eid := int(wl_events[0]["id"]) if not wl_events.is_empty() else (sid ^ now_tick)
			var evt_kind := ""
			if deed_kind == "burn_granary":
				evt_kind = "BuildingBurned"
			elif deed_kind == "raid_caravan":
				evt_kind = "CaravanLost"
			elif deed_kind == "deliver_grain":
				evt_kind = "Rebuilt"
			elif deed_kind == "kill_bandit_captain":
				evt_kind = "BanditCaptainSlain"   # notice-feed only (channels.json notice_only_events): no EventKind, no digest
			if evt_kind != "" and not notice_feed.entry_for_event(evt_kind).is_empty():
				notice_feed.push_event(player_slot, evt_kind, {
					"event_id": lead_eid,
					"settlement_id": sid,
					"player_settlement_id": int(slot_locations.get(player_slot, sid)),
					"in_settlement": int(slot_locations.get(player_slot, sid)) == sid,
					"tick": now_tick,
					"now_ms": now_tick * 1000,
					"importance": 0.9,
					"player_caused": true,
					"text": String(body_map.get(deed_kind, "")),
				})

	# Causal ripple: propagate major deeds to CompanionParty approval and witnessed unlawful deeds to TrialSim.
	zzt = LoadTrace.zz(zzt, "valley_session.gd perform_deed:2863")
	var companion_reactions: Dictionary = {}
	zzt = LoadTrace.zz(zzt, "valley_session.gd perform_deed:2864")
	var crime_record: Dictionary = {}
	zzt = LoadTrace.zz(zzt, "valley_session.gd perform_deed:2865")
	if deed_kind != "none":
		var ripple_tick := _current_chronicle_tick()
		if progression != null and progression.companion_party != null and progression.companion_party.has_slot(player_slot):
			companion_reactions = progression.companion_party.apply_deed(player_slot, deed_kind, 1.0, {
				"settlement_id": sid,
				"tick": ripple_tick,
			})
		var witnessed_deed := bool(opts.get("witnessed", true))
		if witnessed_deed and (deed_kind == "burn_granary" or deed_kind == "raid_caravan"):
			ensure_hub_models(player_slot)
			if hub_cc != null and hub_cc.trials != null:
				crime_record = hub_cc.trials.record_crime(player_slot, {
					"deed_kind": "Arson" if deed_kind == "burn_granary" else "Theft",
					"subtype": deed_kind,
					"faction_id": "crown_watch",
					"bounty_delta": 120 if deed_kind == "burn_granary" else 90,
					"tick": ripple_tick,
					"traced": true,
				})

	zzt = LoadTrace.zz(zzt, "valley_session.gd perform_deed:2885")
	var rec := {
		"ok": true,
		"deed": deed_kind,
		"player_slot": player_slot,
		"settlement_id": sid,
		"settlement_name": settlement_name(sid),
		"tick": int(chronicle.call(&"get_tick")),
		"date": String(chronicle.call(&"get_date")),
		"state_hash_before": hash_before,
		"state_hash_after": String(chronicle.call(&"state_hash")),
		"diverged": String(chronicle.call(&"state_hash")) != hash_before,
		"prices_before": pb_before,
		"prices_after": pb_after,
		"map_hash_before": map_before,
		"map_hash_after": valley_map.map_state_hash(),
		"worldline_events": wl_events,
		"companion_reactions": companion_reactions,
		"crime_record": crime_record,
	}
	zzt = LoadTrace.zz(zzt, "valley_session.gd perform_deed:2904")
	if deed_kind != "none":
		deed_history.append({
			"deed": deed_kind,
			"player_slot": player_slot,
			"settlement_id": sid,
			"tick": int(chronicle.call(&"get_tick")),
			"worldline_count": wl_events.size(),
		})
	zzt = LoadTrace.zz(zzt, "valley_session.gd perform_deed:2912")
	return rec


func _pick_active_caravan_id() -> int:
	var zzt := Time.get_ticks_usec()
	var best_id := 0
	zzt = LoadTrace.zz(zzt, "valley_session.gd _pick_active_caravan_id:2917")
	var best_score := -1.0
	zzt = LoadTrace.zz(zzt, "valley_session.gd _pick_active_caravan_id:2918")
	for c in chronicle.call(&"view").call(&"get_active_caravans"):
		if not (c is Dictionary):
			continue
		var cd: Dictionary = c
		if String(cd.get("status", "idle")) == "idle" or int(cd.get("destination", 0)) == 0:
			continue
		var score := 100000.0 if String(cd.get("status", "")) == "trade" else 0.0
		var cargo: Variant = cd.get("cargo", PackedFloat32Array())
		if cargo is PackedFloat32Array or cargo is Array:
			for v in cargo:
				score += float(v)
		if score > best_score:
			best_score = score
			best_id = int(cd["id"])
	zzt = LoadTrace.zz(zzt, "valley_session.gd _pick_active_caravan_id:2932")
	return best_id


## Builds live Chronicle Book data for `player_slot` at `settlement_id`.
func build_chronicle_book(player_slot: int = 0, settlement_id: int = 0) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var sid := settlement_id if settlement_id != 0 else active_settlement_id
	zzt = LoadTrace.zz(zzt, "valley_session.gd build_chronicle_book:2938")
	return _ChronicleBook.build_book_data(chronicle, sid, player_slot, quest_log)


## Generates live ambient NPC dialogue, market talk, and quest/rumour lines from live Chronicle state.
## Guaranteed 0 unresolved tokens and 0 dev-doc/engine leaks.
func build_dialogue_snapshot(player_slot: int = 0, settlement_id: int = 0) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var sid := settlement_id if settlement_id != 0 else active_settlement_id
	zzt = LoadTrace.zz(zzt, "valley_session.gd build_dialogue_snapshot:2945")
	var sname := settlement_name(sid)
	zzt = LoadTrace.zz(zzt, "valley_session.gd build_dialogue_snapshot:2946")
	var pb := price_board(sid)
	zzt = LoadTrace.zz(zzt, "valley_session.gd build_dialogue_snapshot:2947")
	var grain_row := {}
	zzt = LoadTrace.zz(zzt, "valley_session.gd build_dialogue_snapshot:2948")
	for r: Dictionary in pb.get("goods", []):
		if String(r["theme_id"]) == "grain":
			grain_row = r
			break
	zzt = LoadTrace.zz(zzt, "valley_session.gd build_dialogue_snapshot:2952")
	var g_band := String(grain_row.get("band", "fair"))
	zzt = LoadTrace.zz(zzt, "valley_session.gd build_dialogue_snapshot:2953")
	var g_buy := int(grain_row.get("shop_buy_cp", 12))
	zzt = LoadTrace.zz(zzt, "valley_session.gd build_dialogue_snapshot:2954")
	var st := get_structure_state(sid)

	zzt = LoadTrace.zz(zzt, "valley_session.gd build_dialogue_snapshot:2956")
	var lines: Array[String] = []
	zzt = LoadTrace.zz(zzt, "valley_session.gd build_dialogue_snapshot:2957")
	if bool(st.get("granary_burned", false)):
		lines.append("Ash still drifts off the burned granary in %s; folk are paying %s for a measure of grain." % [sname, VoiceWords.money(g_buy)])
	elif bool(st.get("granary_resupplied", false)):
		lines.append("Fresh grain wagons reached %s at last; the market board has eased to %s (%s)." % [sname, VoiceWords.money(g_buy), g_band])
	else:
		lines.append("Grain trades %s at %s today: %s on the square board." % [g_band, sname, VoiceWords.money(g_buy)])

	zzt = LoadTrace.zz(zzt, "valley_session.gd build_dialogue_snapshot:2964")
	if bool(st.get("bandits_cleared", false)):
		lines.append("Word from the watch: the raider captain troubling %s is down, and the road is breathing easier." % sname)
	zzt = LoadTrace.zz(zzt, "valley_session.gd build_dialogue_snapshot:2966")
	if bool(st.get("caravan_raided", false)):
		lines.append("Merchants at the tavern swear a valley caravan was ambushed on the road — stalls will feel it by week's end.")
	zzt = LoadTrace.zz(zzt, "valley_session.gd build_dialogue_snapshot:2968")
	if bool(st.get("caravan_escorted", false)):
		lines.append("The road guards toast the safe caravan arrival in %s; full packs are stacked by the trading post." % sname)

	zzt = LoadTrace.zz(zzt, "valley_session.gd build_dialogue_snapshot:2971")
	var quests_local: Array[Dictionary] = []
	zzt = LoadTrace.zz(zzt, "valley_session.gd build_dialogue_snapshot:2972")
	for q: Dictionary in quest_director.get_all_quests():
		if int(q.get("settlement_id", 0)) == sid:
			quests_local.append(q)
	zzt = LoadTrace.zz(zzt, "valley_session.gd build_dialogue_snapshot:2975")
	quests_local.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return String(a.get("quest_id", "")) < String(b.get("quest_id", "")))
	zzt = LoadTrace.zz(zzt, "valley_session.gd build_dialogue_snapshot:2976")
	for q in quests_local.slice(0, 4):
		var qstate := String(q.get("state", "active"))
		var surfs: Dictionary = q.get("surfaces", {})
		var clk: Dictionary = q.get("clock", {})
		if qstate == "active":
			lines.append(ScreenWords.w("valley.session.d_left", {"quest_kind": String(surfs.get("title", q.get("quest_kind", "Matter"))), "giver_offer": String(surfs.get("giver_offer", "")), "days_remaining": int(clk.get("days_remaining", 0)), "stage": String(clk.get("stage", "simmer"))}))
		else:
			lines.append("%s [%s]: %s" % [
				String(surfs.get("title", q.get("quest_kind", "Matter"))),
				qstate.to_upper(),
				String(q.get("close_cause", q.get("moot_cause", "Settled in the valley."))),
			])

	zzt = LoadTrace.zz(zzt, "valley_session.gd build_dialogue_snapshot:2989")
	var leak_check := _QuestData.find_dev_doc_leaks("\n".join(lines))
	zzt = LoadTrace.zz(zzt, "valley_session.gd build_dialogue_snapshot:2990")
	var token_leaks := _QuestData.find_unresolved_tokens("\n".join(lines))
	zzt = LoadTrace.zz(zzt, "valley_session.gd build_dialogue_snapshot:2991")
	return {
		"settlement_id": sid,
		"settlement_name": sname,
		"player_slot": player_slot,
		"lines": lines,
		"hash": "\n".join(lines).sha256_text(),
		"dev_doc_leaks": leak_check,
		"token_leaks": token_leaks,
	}


## Captures a canonical 4-surface snapshot for Premise Proof comparison (Prices, Dialogue/Book/Quests, Map, Voxels)
## plus NoticeFeed telemetry for `player_slot`.
func capture_four_surfaces(player_slot: int = 0, settlement_id: int = 0, voxel_hash: String = "") -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var sid := settlement_id if settlement_id != 0 else active_settlement_id
	zzt = LoadTrace.zz(zzt, "valley_session.gd capture_four_surfaces:3006")
	var pb := price_board(sid)
	zzt = LoadTrace.zz(zzt, "valley_session.gd capture_four_surfaces:3007")
	var dlg := build_dialogue_snapshot(player_slot, sid)
	zzt = LoadTrace.zz(zzt, "valley_session.gd capture_four_surfaces:3008")
	var book := build_chronicle_book(player_slot, sid)
	zzt = LoadTrace.zz(zzt, "valley_session.gd capture_four_surfaces:3009")
	var book_txt := _ChronicleBook.export_plain_text_from_data(book)
	zzt = LoadTrace.zz(zzt, "valley_session.gd capture_four_surfaces:3010")
	var map_sum := valley_map.summary_for_settlement(sid)
	zzt = LoadTrace.zz(zzt, "valley_session.gd capture_four_surfaces:3011")
	var st := get_structure_state(sid)
	zzt = LoadTrace.zz(zzt, "valley_session.gd capture_four_surfaces:3012")
	var v_hash := voxel_hash if voxel_hash != "" else String(voxel_hashes.get(sid, _logical_voxel_signature(sid)))
	zzt = LoadTrace.zz(zzt, "valley_session.gd capture_four_surfaces:3013")
	var grain_p := 1.0
	zzt = LoadTrace.zz(zzt, "valley_session.gd capture_four_surfaces:3014")
	var grain_band := "fair"
	zzt = LoadTrace.zz(zzt, "valley_session.gd capture_four_surfaces:3015")
	var grain_buy_cp := 12
	zzt = LoadTrace.zz(zzt, "valley_session.gd capture_four_surfaces:3016")
	for r: Dictionary in pb.get("goods", []):
		if String(r["theme_id"]) == "grain":
			grain_p = float(r["price"])
			grain_band = String(r["band"])
			grain_buy_cp = int(r["shop_buy_cp"])
			break

	zzt = LoadTrace.zz(zzt, "valley_session.gd capture_four_surfaces:3023")
	var wl_count := 0
	zzt = LoadTrace.zz(zzt, "valley_session.gd capture_four_surfaces:3024")
	var max_why := 0
	zzt = LoadTrace.zz(zzt, "valley_session.gd capture_four_surfaces:3025")
	var view: Object = chronicle.call(&"view")
	zzt = LoadTrace.zz(zzt, "valley_session.gd capture_four_surfaces:3026")
	for ev_v in chronicle.call(&"events_since", 0, 0.0, false):
		if ev_v is Dictionary:
			var ev: Dictionary = ev_v
			if String(ev.get("text", "")).strip_edges().begins_with("PLAYER "):
				continue
			var eid := int(ev.get("id", 0))
			if bool(view.call(&"worldline", eid)):
				wl_count += 1
				var we: Array = view.call(&"why_events", eid)
				max_why = maxi(max_why, we.size())

	zzt = LoadTrace.zz(zzt, "valley_session.gd capture_four_surfaces:3037")
	var nf_hash: String = RealmRng.hash_variant(notice_feed.to_dict(player_slot)) if (notice_feed != null and notice_feed.has_slot(player_slot)) else ""
	zzt = LoadTrace.zz(zzt, "valley_session.gd capture_four_surfaces:3038")
	var nf_toasts: int = notice_feed.get_toasts(player_slot).size() if (notice_feed != null and notice_feed.has_slot(player_slot)) else 0
	zzt = LoadTrace.zz(zzt, "valley_session.gd capture_four_surfaces:3039")
	var nf_journal: int = notice_feed.get_journal(player_slot).size() if (notice_feed != null and notice_feed.has_slot(player_slot)) else 0

	zzt = LoadTrace.zz(zzt, "valley_session.gd capture_four_surfaces:3041")
	return {
		"settlement_id": sid,
		"settlement_name": settlement_name(sid),
		"tick": int(chronicle.call(&"get_tick")),
		"date": String(chronicle.call(&"get_date")),
		"chronicle_state_hash": String(chronicle.call(&"state_hash")),
		"surface_1_prices": {
			"hash": prices_hash(sid),
			"grain_price": grain_p,
			"grain_band": grain_band,
			"grain_buy_cp": grain_buy_cp,
			"goods": pb.get("goods", []),
		},
		"surface_2_dialogue_book": {
			"dialogue_hash": String(dlg["hash"]),
			"book_hash": book_txt.sha256_text(),
			"combined_hash": (String(dlg["hash"]) + "|" + book_txt.sha256_text()).sha256_text(),
			"lines": dlg["lines"],
			"worldline_event_count": wl_count,
			"max_why_depth": max_why,
			"dev_doc_leaks": dlg["dev_doc_leaks"],
			"token_leaks": dlg["token_leaks"],
			"open_situations": (view.call(&"get_active_situations", sid) as Array).size(),
		},
		"surface_3_local_map": {
			"hash": valley_map.map_state_hash(),
			"famine": bool(map_sum.get("famine", false)),
			"burned_granary": bool(map_sum.get("burned_granary", false)),
			"alert_badges": map_sum.get("alert_badges", []),
			"active_caravans": valley_map.active_road_caravans(8).size(),
		},
		"surface_4_voxels": {
			"hash": v_hash,
			"granary_burned": bool(st.get("granary_burned", false)),
			"granary_condition": int(st.get("granary_condition", 100)),
			"granary_resupplied": bool(st.get("granary_resupplied", false)),
			"bandits_cleared": bool(st.get("bandits_cleared", false)),
		},
		"notice_feed": {
			"hash": nf_hash,
			"toast_count": nf_toasts,
			"journal_count": nf_journal,
		},
	}


func _logical_voxel_signature(sid: int) -> String:
	var zzt := Time.get_ticks_usec()
	var st := get_structure_state(sid)
	zzt = LoadTrace.zz(zzt, "valley_session.gd _logical_voxel_signature:3089")
	return ("V|%d|burn=%s|cond=%d|res=%s|clr=%s|cr=%s|ce=%s" % [
		sid, str(st["granary_burned"]), int(st["granary_condition"]),
		str(st["granary_resupplied"]), str(st["bandits_cleared"]),
		str(st["caravan_raided"]), str(st["caravan_escorted"]),
	]).sha256_text()


static func normalize_save_path(path: String) -> String:
	var zzt := Time.get_ticks_usec()
	var p := path.strip_edges()
	zzt = LoadTrace.zz(zzt, "valley_session.gd normalize_save_path:3098")
	if p == "":
		return ""
	zzt = LoadTrace.zz(zzt, "valley_session.gd normalize_save_path:3100")
	if not p.ends_with(SaveGame.SAVE_EXT):
		p += SaveGame.SAVE_EXT
	zzt = LoadTrace.zz(zzt, "valley_session.gd normalize_save_path:3102")
	return p


static func _has_non_ascii(s: String) -> bool:
	var zzt := Time.get_ticks_usec()
	for i in s.length():
		if s.unicode_at(i) > 127:
			return true
	zzt = LoadTrace.zz(zzt, "valley_session.gd _has_non_ascii:3109")
	return false


static func _ascii_stage_path(tag: String) -> String:
	var zzt := Time.get_ticks_usec()
	return OS.get_temp_dir().path_join("realm_valley_%s_%d_%d.rlmsav" % [tag, OS.get_process_id(), Time.get_ticks_usec()])


static func _stamp_envelope_theme_id(raw_bytes: PackedByteArray, target_theme: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var norm := target_theme.strip_edges().to_lower()
	zzt = LoadTrace.zz(zzt, "valley_session.gd _stamp_envelope_theme_id:3118")
	if norm == "" or raw_bytes.is_empty():
		return {"ok": true, "changed": false, "bytes": raw_bytes, "envelope": {}}
	zzt = LoadTrace.zz(zzt, "valley_session.gd _stamp_envelope_theme_id:3120")
	var rd := SaveGame.read_envelope(raw_bytes)
	zzt = LoadTrace.zz(zzt, "valley_session.gd _stamp_envelope_theme_id:3121")
	if not bool(rd.get("ok", false)):
		return rd
	zzt = LoadTrace.zz(zzt, "valley_session.gd _stamp_envelope_theme_id:3123")
	var env: Dictionary = rd["envelope"]
	zzt = LoadTrace.zz(zzt, "valley_session.gd _stamp_envelope_theme_id:3124")
	var hdr: Dictionary = (env.get("header", {}) as Dictionary).duplicate(true)
	zzt = LoadTrace.zz(zzt, "valley_session.gd _stamp_envelope_theme_id:3125")
	if String(hdr.get("theme_id", "")).strip_edges().to_lower() == norm:
		return {"ok": true, "changed": false, "bytes": raw_bytes, "envelope": env}
	zzt = LoadTrace.zz(zzt, "valley_session.gd _stamp_envelope_theme_id:3127")
	hdr["theme_id"] = norm
	zzt = LoadTrace.zz(zzt, "valley_session.gd _stamp_envelope_theme_id:3128")
	var built := SaveGame.build_envelope(
		hdr,
		env.get("chunks", []),
		int(env.get("format_version", SaveGame.FORMAT_VERSION)),
		int(env.get("contract_major", SaveGame.CONTRACT_MAJOR)),
		int(env.get("contract_minor", SaveGame.CONTRACT_MINOR)),
		true
	)
	zzt = LoadTrace.zz(zzt, "valley_session.gd _stamp_envelope_theme_id:3136")
	if not bool(built.get("ok", false)):
		return built
	zzt = LoadTrace.zz(zzt, "valley_session.gd _stamp_envelope_theme_id:3138")
	var out_bytes: PackedByteArray = built["bytes"]
	zzt = LoadTrace.zz(zzt, "valley_session.gd _stamp_envelope_theme_id:3139")
	var re_rd := SaveGame.read_envelope(out_bytes)
	zzt = LoadTrace.zz(zzt, "valley_session.gd _stamp_envelope_theme_id:3140")
	return {
		"ok": bool(re_rd.get("ok", false)),
		"changed": true,
		"bytes": out_bytes,
		"envelope": re_rd.get("envelope", env),
		"error": String(re_rd.get("error", "")),
	}


## Saves the complete integrated Living Valley session to ONE single Format-3 `.rlmsav` file via SaveGame.
## Contains Chronicle binary chunks + PLYR (notice_feed, quest_log, swim, needs) + QDIR + TRVL + ECON + END_.
func save_valley(path: String, voxel_summary: Dictionary = {}, opts: Dictionary = {}) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if chronicle == null or not game_session.is_chronicle_ready():
		return {"ok": false, "error": "Session not booted"}
	zzt = LoadTrace.zz(zzt, "valley_session.gd save_valley:3154")
	if before_save.is_valid():
		before_save.call()          # the Chronicle has lived the hours the sky has (LivingClock.catch_up)
	zzt = LoadTrace.zz(zzt, "valley_session.gd save_valley:3156")
	flush_p5_day()  # a P5 day still in its slices is finished before it is written
	zzt = LoadTrace.zz(zzt, "valley_session.gd save_valley:3157")
	reconcile_purses()
	zzt = LoadTrace.zz(zzt, "valley_session.gd save_valley:3158")
	var save_path := normalize_save_path(path)
	zzt = LoadTrace.zz(zzt, "valley_session.gd save_valley:3159")
	if save_path == "":
		return {"ok": false, "error": "save path must not be empty"}
	zzt = LoadTrace.zz(zzt, "valley_session.gd save_valley:3161")
	if not voxel_summary.is_empty():
		last_voxel_state_summary = voxel_summary.duplicate(true)

	zzt = LoadTrace.zz(zzt, "valley_session.gd save_valley:3164")
	game_session.theme_id = theme_id
	zzt = LoadTrace.zz(zzt, "valley_session.gd save_valley:3165")
	var save_opts := opts.duplicate(true)
	zzt = LoadTrace.zz(zzt, "valley_session.gd save_valley:3166")
	if not save_opts.has("label"):
		save_opts["label"] = "%s (%s)" % [settlement_name(active_settlement_id), preset_name]
	zzt = LoadTrace.zz(zzt, "valley_session.gd save_valley:3168")
	if not save_opts.has("format"):
		save_opts["format"] = SaveGame.FORMAT_VERSION

	zzt = LoadTrace.zz(zzt, "valley_session.gd save_valley:3171")
	var abs_target := ProjectSettings.globalize_path(save_path) if (save_path.begins_with("res://") or save_path.begins_with("user://")) else save_path
	zzt = LoadTrace.zz(zzt, "valley_session.gd save_valley:3172")
	var res: Dictionary
	zzt = LoadTrace.zz(zzt, "valley_session.gd save_valley:3173")
	if _has_non_ascii(abs_target):
		var stage_p := _ascii_stage_path("sv")
		var stage_opts := save_opts.duplicate(true)
		stage_opts["keep_backup"] = false
		res = game_session.save_to_file(stage_p, stage_opts)
		if bool(res.get("ok", false)):
			var raw_bytes := FileAccess.get_file_as_bytes(stage_p)
			DirAccess.remove_absolute(stage_p)
			if int(save_opts.get("format", SaveGame.FORMAT_VERSION)) == SaveGame.FORMAT_VERSION and theme_id != "":
				var stamped := _stamp_envelope_theme_id(raw_bytes, theme_id)
				if bool(stamped.get("ok", false)) and bool(stamped.get("changed", false)):
					raw_bytes = stamped["bytes"]
					res["envelope"] = stamped["envelope"]
			var aw := SaveGame.atomic_write(abs_target, raw_bytes, bool(save_opts.get("keep_backup", true)), String(save_opts.get("backup_path", "")))
			if not bool(aw.get("ok", false)):
				return aw
			res["path"] = String(aw.get("path", abs_target))
			res["envelope"] = aw.get("envelope", {})
		else:
			if FileAccess.file_exists(stage_p):
				DirAccess.remove_absolute(stage_p)
	else:
		res = game_session.save_to_file(save_path, save_opts)
		if bool(res.get("ok", false)) and int(save_opts.get("format", SaveGame.FORMAT_VERSION)) == SaveGame.FORMAT_VERSION and theme_id != "":
			var written_path := String(res.get("path", save_path))
			var env_cur: Dictionary = res.get("envelope", {})
			var hdr_cur: Dictionary = env_cur.get("header", {})
			if String(hdr_cur.get("theme_id", "")).strip_edges().to_lower() != theme_id:
				var raw_cur := FileAccess.get_file_as_bytes(written_path)
				var stamped2 := _stamp_envelope_theme_id(raw_cur, theme_id)
				if bool(stamped2.get("ok", false)) and bool(stamped2.get("changed", false)):
					# Previous save backup was already written by game_session.save_to_file(), so do not overwrite .bak.
					var aw2 := SaveGame.atomic_write(written_path, stamped2["bytes"], false, "")
					if not bool(aw2.get("ok", false)):
						return aw2
					res["envelope"] = aw2["envelope"]

	zzt = LoadTrace.zz(zzt, "valley_session.gd save_valley:3210")
	if not bool(res.get("ok", false)):
		return res
	zzt = LoadTrace.zz(zzt, "valley_session.gd save_valley:3212")
	var final_written_path := String(res.get("path", save_path))
	zzt = LoadTrace.zz(zzt, "valley_session.gd save_valley:3213")
	if telemetry != null and telemetry.enabled:
		telemetry.flush_sidecar(final_written_path)
	zzt = LoadTrace.zz(zzt, "valley_session.gd save_valley:3215")
	var env: Dictionary = res.get("envelope", {})
	zzt = LoadTrace.zz(zzt, "valley_session.gd save_valley:3216")
	var chunk_tags: Array[String] = []
	zzt = LoadTrace.zz(zzt, "valley_session.gd save_valley:3217")
	for ch_v in env.get("chunks", []):
		if ch_v is Dictionary:
			chunk_tags.append(String((ch_v as Dictionary).get("tag", "")))
	zzt = LoadTrace.zz(zzt, "valley_session.gd save_valley:3220")
	return {
		"ok": true,
		"path": String(res.get("path", save_path)),
		"format_version": int(env.get("format_version", SaveGame.FORMAT_VERSION)),
		"theme_id": theme_id,
		"chunks": chunk_tags,
		"chronicle_state_hash": String(chronicle.call(&"state_hash")),
		"tick": int(chronicle.call(&"get_tick")),
		"date": String(chronicle.call(&"get_date")),
		"envelope": env,
	}


## Loads a single-file `.rlmsav` save atomically into this session via GameSession + SaveGame.
## Transactional: corrupt envelopes, CRC mismatches, bad chunk schemas, or malformed TRVL/ECON payloads
## are rejected BEFORE committing and roll back all subsystems so the live session stays untouched.
func load_valley(path: String, opts: Dictionary = {}) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if not ClassDB.class_exists(&"Chronicle"):
		return {"ok": false, "error": "Chronicle GDExtension class is not registered"}
	zzt = LoadTrace.zz(zzt, "valley_session.gd load_valley:3239")
	if not quest_data.loaded:
		quest_data.load_all()
	zzt = LoadTrace.zz(zzt, "valley_session.gd load_valley:3241")
	flush_p5_day()  # the day in progress belongs to the journey being left
	zzt = LoadTrace.zz(zzt, "valley_session.gd load_valley:3242")
	var save_path := normalize_save_path(path)
	zzt = LoadTrace.zz(zzt, "valley_session.gd load_valley:3243")
	if save_path == "":
		return {"ok": false, "error": "load path must not be empty"}

	# Every registered save subsystem as it stands, before the begin_load calls below empty them (the war band, the
	# siege, the court, ...): a load that fails, whether the file is missing, truncated or refused, puts them back
	# (QA audit 1, round 2 #1: a failed F9 used to leave the band and the court empty).
	zzt = LoadTrace.zz(zzt, "valley_session.gd load_valley:3249")
	var pre_subs := game_session.snapshot_subsystems()
	zzt = LoadTrace.zz(zzt, "valley_session.gd load_valley:3250")
	_econ_adapter.begin_staged_load()
	zzt = LoadTrace.zz(zzt, "valley_session.gd load_valley:3251")
	_valley_adapter.begin_staged_load()
	zzt = LoadTrace.zz(zzt, "valley_session.gd load_valley:3252")
	player_save.begin_staged_load()
	zzt = LoadTrace.zz(zzt, "valley_session.gd load_valley:3253")
	ValleyPeopleSave.begin_load(self)
	zzt = LoadTrace.zz(zzt, "valley_session.gd load_valley:3254")
	ValleyMountSave.begin_load(self)  # prod-mount
	zzt = LoadTrace.zz(zzt, "valley_session.gd load_valley:3255")
	ValleyLandSave.begin_load(self)  # lane N land
	zzt = LoadTrace.zz(zzt, "valley_session.gd load_valley:3256")
	ValleyEarthSave.begin_load(self)  # lane DG
	zzt = LoadTrace.zz(zzt, "valley_session.gd load_valley:3257")
	ValleyWaterSave.begin_load(self)  # lane N water
	zzt = LoadTrace.zz(zzt, "valley_session.gd load_valley:3258")
	if realm_watch != null and realm_watch._adapter != null:
		realm_watch._adapter.begin_staged_load()  # lane M
	zzt = LoadTrace.zz(zzt, "valley_session.gd load_valley:3260")
	var pre_band := WarBandSave.snapshot(self)  # a failed load gives the band back (rollback below)
	zzt = LoadTrace.zz(zzt, "valley_session.gd load_valley:3261")
	WarBandSave.begin_load(self)  # P5 war band
	zzt = LoadTrace.zz(zzt, "valley_session.gd load_valley:3262")
	ValleySiege.state_of(self).begin_staged_load()  # the walked town's siege
	zzt = LoadTrace.zz(zzt, "valley_session.gd load_valley:3263")
	ValleyCourt.begin_load(self)  # W lord play: the court
	zzt = LoadTrace.zz(zzt, "valley_session.gd load_valley:3264")
	ValleyExtendedSave.begin_load(self)
	zzt = LoadTrace.zz(zzt, "valley_session.gd load_valley:3265")
	ValleyNeedsSave.begin_load(self)  # lane N needs
	zzt = LoadTrace.zz(zzt, "valley_session.gd load_valley:3266")
	ValleyShareSave.begin_load(self)  # lane N share
	zzt = LoadTrace.zz(zzt, "valley_session.gd load_valley:3267")
	ValleyWakingSave.begin_load(self)  # lane N waking
	zzt = LoadTrace.zz(zzt, "valley_session.gd load_valley:3268")
	ValleySickness.begin_load(self)  # cloud WE
	zzt = LoadTrace.zz(zzt, "valley_session.gd load_valley:3269")
	ValleyHomesteadSave.begin_load(self)  # lane N home
	zzt = LoadTrace.zz(zzt, "valley_session.gd load_valley:3270")
	ValleyWorksSave.begin_load(self)  # lane DG: built pieces
	zzt = LoadTrace.zz(zzt, "valley_session.gd load_valley:3271")
	ValleyHamletSave.begin_load(self)  # lane DG
	zzt = LoadTrace.zz(zzt, "valley_session.gd load_valley:3272")
	RegionLay.begin_load(self)      # a save from before the country has no record, and must not inherit the running journey's
	zzt = LoadTrace.zz(zzt, "valley_session.gd load_valley:3273")
	WildEncounterLog.begin_load(self)  # cloud Y: a save from before encounters keeps nobody on the road
	zzt = LoadTrace.zz(zzt, "valley_session.gd load_valley:3274")
	HamletBook.begin_load(self)  # cloud MQ, the same for the hamlets
	zzt = LoadTrace.zz(zzt, "valley_session.gd load_valley:3275")
	PleaBook.begin_load(self)  # cloud MQ: a save from before the pleas keeps none of the journey being left
	zzt = LoadTrace.zz(zzt, "valley_session.gd load_valley:3276")
	OnwardLog.begin_load(self)  # cloud Y: a save from before the threads begins them afresh
	zzt = LoadTrace.zz(zzt, "valley_session.gd load_valley:3277")
	var pre_ext := ValleyExtendedSave.snapshot_all(self)

	# Full pre-load snapshot so any mid-load failure (including saves with a different slot set)
	# rolls back every subsystem with ZERO residual slot leaks or mutations.
	zzt = LoadTrace.zz(zzt, "valley_session.gd load_valley:3281")
	var pre_qlog := quest_log.to_save_dict()
	zzt = LoadTrace.zz(zzt, "valley_session.gd load_valley:3282")
	var pre_qdir := quest_director.to_save_dict()
	zzt = LoadTrace.zz(zzt, "valley_session.gd load_valley:3283")
	var pre_swim_slots := swim.slot_ids()
	zzt = LoadTrace.zz(zzt, "valley_session.gd load_valley:3284")
	var pre_swim_states := {}
	zzt = LoadTrace.zz(zzt, "valley_session.gd load_valley:3285")
	for sw_s: int in pre_swim_slots:
		pre_swim_states[sw_s] = swim.to_dict(sw_s)
	zzt = LoadTrace.zz(zzt, "valley_session.gd load_valley:3287")
	var pre_needs_mode := needs.mode
	zzt = LoadTrace.zz(zzt, "valley_session.gd load_valley:3288")
	var pre_needs_slots := needs.slot_ids()
	zzt = LoadTrace.zz(zzt, "valley_session.gd load_valley:3289")
	var pre_needs_states := {}
	zzt = LoadTrace.zz(zzt, "valley_session.gd load_valley:3290")
	for nd_s: int in pre_needs_slots:
		pre_needs_states[nd_s] = needs.to_dict(nd_s)
	zzt = LoadTrace.zz(zzt, "valley_session.gd load_valley:3292")
	var pre_valley_shared := _valley_adapter.save_shared_dict()
	zzt = LoadTrace.zz(zzt, "valley_session.gd load_valley:3293")
	var pre_theme_id := theme_id
	zzt = LoadTrace.zz(zzt, "valley_session.gd load_valley:3294")
	var pre_player_needs_mode := player_needs_mode
	zzt = LoadTrace.zz(zzt, "valley_session.gd load_valley:3295")
	var pre_weather_snap := weather_sim.export_state_dict(true) if weather_sim != null else {}
	zzt = LoadTrace.zz(zzt, "valley_session.gd load_valley:3296")
	var pre_weather_override := weather_override_state
	zzt = LoadTrace.zz(zzt, "valley_session.gd load_valley:3297")
	var pre_m9_world_snap := m9_world.save_json() if m9_world != null else ""
	zzt = LoadTrace.zz(zzt, "valley_session.gd load_valley:3298")
	var pre_m9_bridge_snap := RealmRng.canonical_json(m9_spell_bridge.export_state_dict()) if m9_spell_bridge != null else ""
	zzt = LoadTrace.zz(zzt, "valley_session.gd load_valley:3299")
	var pre_livelihoods_snap := RealmRng.canonical_json(livelihoods.export_state_dict()) if livelihoods != null else ""
	zzt = LoadTrace.zz(zzt, "valley_session.gd load_valley:3300")
	var pre_maritime_snap: Dictionary = maritime_sim.export_state_dict(true) if maritime_sim != null else _staged_maritime_state.duplicate(true)
	zzt = LoadTrace.zz(zzt, "valley_session.gd load_valley:3301")
	var pre_shipyard_snap: Dictionary = shipyard_sim.export_state_dict(true) if shipyard_sim != null else _staged_shipyard_state.duplicate(true)
	zzt = LoadTrace.zz(zzt, "valley_session.gd load_valley:3302")
	var pre_campcraft_snap: Dictionary = campcraft_sim.export_state_dict() if campcraft_sim != null else _staged_campcraft_state.duplicate(true)
	zzt = LoadTrace.zz(zzt, "valley_session.gd load_valley:3303")
	var pre_election_snap: Dictionary = election_sim.export_state_dict() if election_sim != null else _staged_election_state.duplicate(true)
	zzt = LoadTrace.zz(zzt, "valley_session.gd load_valley:3304")
	var pre_gather_snap: Dictionary = {}
	zzt = LoadTrace.zz(zzt, "valley_session.gd load_valley:3305")
	if gather_sim != null:
		for g_sl: Variant in gather_sim.ledgers_by_slot.keys():
			pre_gather_snap[str(int(g_sl))] = gather_sim.to_gath_slot_dict(int(g_sl))
	else:
		pre_gather_snap = _staged_gather_state.duplicate(true)
	zzt = LoadTrace.zz(zzt, "valley_session.gd load_valley:3310")
	var pre_slot_locs := slot_locations.duplicate(true)
	zzt = LoadTrace.zz(zzt, "valley_session.gd load_valley:3311")
	var pre_travel_hist := travel_history_by_slot.duplicate(true)
	zzt = LoadTrace.zz(zzt, "valley_session.gd load_valley:3312")
	var pre_econ_shared := _econ_adapter.save_shared_dict()
	zzt = LoadTrace.zz(zzt, "valley_session.gd load_valley:3313")
	var pre_econ_slots := {}
	zzt = LoadTrace.zz(zzt, "valley_session.gd load_valley:3314")
	for p_s in surfaces._players.keys():
		pre_econ_slots[int(p_s)] = _econ_adapter.to_dict(int(p_s))
	zzt = LoadTrace.zz(zzt, "valley_session.gd load_valley:3316")
	var pre_sd_save := SiteDungeonSave.of(self)
	zzt = LoadTrace.zz(zzt, "valley_session.gd load_valley:3317")
	var pre_sd_shared: Dictionary = pre_sd_save.save_shared_dict() if pre_sd_save != null else {}
	zzt = LoadTrace.zz(zzt, "valley_session.gd load_valley:3318")
	var pre_sd_slots := {}
	zzt = LoadTrace.zz(zzt, "valley_session.gd load_valley:3319")
	if pre_sd_save != null:
		for sd_sl in pre_sd_save.slots.keys():
			pre_sd_slots[int(sd_sl)] = pre_sd_save.to_dict(int(sd_sl))

	zzt = LoadTrace.zz(zzt, "valley_session.gd load_valley:3323")
	var load_opts := opts.duplicate(true)
	zzt = LoadTrace.zz(zzt, "valley_session.gd load_valley:3324")
	if not load_opts.has("schema_path"):
		load_opts["schema_path"] = _DataRoot.schema_path()
	zzt = LoadTrace.zz(zzt, "valley_session.gd load_valley:3326")
	load_opts["load_chronicle"] = true

	zzt = LoadTrace.zz(zzt, "valley_session.gd load_valley:3328")
	var abs_target := ProjectSettings.globalize_path(save_path) if (save_path.begins_with("res://") or save_path.begins_with("user://")) else save_path
	zzt = LoadTrace.zz(zzt, "valley_session.gd load_valley:3329")
	var res: Dictionary
	zzt = LoadTrace.zz(zzt, "valley_session.gd load_valley:3330")
	var rec_from_bak := false
	zzt = LoadTrace.zz(zzt, "valley_session.gd load_valley:3331")
	if _has_non_ascii(abs_target):
		var rec := SaveGame.load_file_with_recovery(abs_target, String(load_opts.get("backup_path", "")))
		if not bool(rec.get("ok", false)):
			game_session.restore_subsystems(pre_subs)
			_econ_adapter.clear_staged_load()
			_valley_adapter.clear_staged_load()
			WarBandSave.restore(self, pre_band)
			_wire_live_hooks()
			return rec
		rec_from_bak = bool(rec.get("recovered_from_backup", false))
		var src_path := String(rec.get("path", abs_target))
		var stage_p := _ascii_stage_path("ld")
		var sf := FileAccess.open(stage_p, FileAccess.WRITE)
		if sf == null:
			game_session.restore_subsystems(pre_subs)
			_econ_adapter.clear_staged_load()
			_valley_adapter.clear_staged_load()
			WarBandSave.restore(self, pre_band)
			_wire_live_hooks()
			return {"ok": false, "error": "cannot create ASCII stage file"}
		sf.store_buffer(FileAccess.get_file_as_bytes(src_path))
		sf.close()
		var stage_opts := load_opts.duplicate(true)
		stage_opts["backup_path"] = ""
		res = game_session.load_from_file(stage_p, stage_opts)
		DirAccess.remove_absolute(stage_p)
		if bool(res.get("ok", false)):
			res["path"] = src_path
			res["recovered_from_backup"] = rec_from_bak
	else:
		res = game_session.load_from_file(save_path, load_opts)
	zzt = LoadTrace.zz(zzt, "valley_session.gd load_valley:3362")
	if not bool(res.get("ok", false)):
		# Roll back every subsystem (including removing any extra slots introduced before failure).
		game_session.restore_subsystems(pre_subs)  # every subsystem as it was before the begin_load calls above emptied it
		quest_log.from_save_dict(pre_qlog)
		quest_director.from_save_dict(pre_qdir)
		for sw_s: int in swim.slot_ids():
			if not (sw_s in pre_swim_slots):
				swim.unregister_slot(sw_s)
		for sw_s: int in pre_swim_slots:
			swim.from_dict(sw_s, pre_swim_states[sw_s])
		needs.set_mode(pre_needs_mode)
		for nd_s: int in needs.slot_ids():
			if not (nd_s in pre_needs_slots):
				needs.unregister_slot(nd_s)
		for nd_s: int in pre_needs_slots:
			needs.from_dict(nd_s, pre_needs_states[nd_s])
		_valley_adapter.load_shared_dict(pre_valley_shared)
		theme_id = pre_theme_id
		game_session.theme_id = pre_theme_id
		set_player_needs_mode(pre_player_needs_mode)
		if weather_sim != null and not pre_weather_snap.is_empty():
			weather_sim.import_state_dict(pre_weather_snap, true)
		weather_override_state = pre_weather_override
		if m9_world != null and pre_m9_world_snap != "":
			m9_world.load_json(pre_m9_world_snap)
		if m9_spell_bridge != null and pre_m9_bridge_snap != "":
			var pb := RealmRng.parse_json_safe(pre_m9_bridge_snap)
			if bool(pb.get("ok", false)):
				m9_spell_bridge.import_state_dict(pb["value"])
		if livelihoods != null and pre_livelihoods_snap != "":
			var pl := RealmRng.parse_json_safe(pre_livelihoods_snap)
			if bool(pl.get("ok", false)):
				livelihoods.import_state_dict(pl["value"])
		_staged_maritime_state = pre_maritime_snap
		_staged_shipyard_state = pre_shipyard_snap
		_staged_campcraft_state = pre_campcraft_snap
		_staged_election_state = pre_election_snap
		_staged_gather_state = pre_gather_snap
		slot_locations = pre_slot_locs
		travel_history_by_slot = pre_travel_hist
		_econ_adapter.load_shared_dict(pre_econ_shared)
		for p_s: int in pre_econ_slots.keys():
			_econ_adapter.from_dict(p_s, pre_econ_slots[p_s])
		var rb_sd := SiteDungeonSave.of(self)
		if rb_sd != null:
			rb_sd.load_shared_dict(pre_sd_shared)
			var cur_sd_slots := rb_sd.slots.keys().duplicate()
			for cur_sl in cur_sd_slots:
				if not pre_sd_slots.has(int(cur_sl)):
					rb_sd.slots.erase(int(cur_sl))
			for pre_sl: int in pre_sd_slots.keys():
				rb_sd.from_dict(pre_sl, pre_sd_slots[pre_sl])
		_econ_adapter.clear_staged_load()
		_valley_adapter.clear_staged_load()
		player_save.begin_staged_load()
		_ledger_adapter.staged.clear()
		_progress_adapter.staged.clear()
		_progress_adapter.staged_shared = null
		ValleyExtendedSave.restore_snapshot(self, pre_ext)
		WarBandSave.restore(self, pre_band)
		_wire_live_hooks()
		return res

	# Post-commit rebind onto the newly committed GameSession (chronicle, slots, bus, notice_feed).
	zzt = LoadTrace.zz(zzt, "valley_session.gd load_valley:3426")
	chronicle = game_session.chronicle
	zzt = LoadTrace.zz(zzt, "valley_session.gd load_valley:3427")
	notice_feed = game_session.notice_feed
	zzt = LoadTrace.zz(zzt, "valley_session.gd load_valley:3428")
	surfaces.slots = game_session.slots
	zzt = LoadTrace.zz(zzt, "valley_session.gd load_valley:3429")
	surfaces.bus = game_session.bus
	# The loaded journey's rules, before anything below reads them (Continue boots a session that never had them).
	zzt = LoadTrace.zz(zzt, "valley_session.gd load_valley:3431")
	var rules_before := game_session.config_overrides
	zzt = LoadTrace.zz(zzt, "valley_session.gd load_valley:3432")
	game_session.config_overrides = LiveCadence.with_live_knobs(_JourneyKnobs.world_rules(preset_name, own_rules) if rules_kept else {}, opts)
	zzt = LoadTrace.zz(zzt, "valley_session.gd load_valley:3433")
	surfaces.apply_knobs(game_session.config_overrides)    # economy.trade_terms

	# Restore exact per-slot PlayerSlots metadata (last_client_seq, focus_province, joined, flags)
	# so ValleySurfaces.slot_hash() and monotonic client_seq continue bit-identically.
	zzt = LoadTrace.zz(zzt, "valley_session.gd load_valley:3437")
	var valid_slots := {}
	zzt = LoadTrace.zz(zzt, "valley_session.gd load_valley:3438")
	for slot_i: int in _econ_adapter.restored_slot_meta.keys():
		var meta: Dictionary = _econ_adapter.restored_slot_meta[slot_i]
		var pid := int(meta.get("person_id", game_session.slots.person_of(slot_i)))
		game_session.slots.join(pid, int(meta.get("joined", 0)), slot_i)
		game_session.slots.set_focus(slot_i, int(meta.get("focus_province", 0)))
		var row := game_session.slots.row(slot_i)
		row["last_client_seq"] = int(meta.get("last_client_seq", 0))
		if (int(meta.get("flags", PlayerSlots.ACTIVE)) & PlayerSlots.ACTIVE) == 0:
			game_session.slots.leave(slot_i)
		valid_slots[slot_i] = true
	zzt = LoadTrace.zz(zzt, "valley_session.gd load_valley:3448")
	for sl in game_session.active_slot_ids():
		valid_slots[sl] = true
	zzt = LoadTrace.zz(zzt, "valley_session.gd load_valley:3450")
	for sl in slot_locations.keys():
		valid_slots[int(sl)] = true

	# Prune stale slots from pre-load swim / needs state if loading a save with fewer slots.
	zzt = LoadTrace.zz(zzt, "valley_session.gd load_valley:3454")
	for sw_sl: int in swim.slot_ids():
		if not valid_slots.has(sw_sl):
			swim.unregister_slot(sw_sl)
	zzt = LoadTrace.zz(zzt, "valley_session.gd load_valley:3457")
	for nd_sl: int in needs.slot_ids():
		if not valid_slots.has(nd_sl):
			needs.unregister_slot(nd_sl)

	zzt = LoadTrace.zz(zzt, "valley_session.gd load_valley:3461")
	if not _valley_adapter.restored_shared:
		saved_ground_rev = 0
		saved_country_shape = RegionDesign.FIRST_KEPT
		plants_rev = 0
		kept_places = []
		home_land_rev = 0
		home_land_seed = world_seed      # a save from before the valley kept its own state
		home_land = ""
		lands_told = false
		country_rev = RegionSwitch.UNSAID
	zzt = LoadTrace.zz(zzt, "valley_session.gd load_valley:3471")
	if country_rev == RegionSwitch.UNSAID:
		var lay := RegionLay.register(self)
		country_rev = RegionSwitch.of_save(country_rev, lay != null and not lay.records.is_empty())
	zzt = LoadTrace.zz(zzt, "valley_session.gd load_valley:3474")
	RegionSwitch.play(country_rev)
	zzt = LoadTrace.zz(zzt, "valley_session.gd load_valley:3475")
	var env: Dictionary = res.get("envelope", {})
	zzt = LoadTrace.zz(zzt, "valley_session.gd load_valley:3476")
	var hdr_after: Dictionary = env.get("header", {})
	zzt = LoadTrace.zz(zzt, "valley_session.gd load_valley:3477")
	if _valley_adapter.restored_theme_id != "":
		set_theme_id(_valley_adapter.restored_theme_id)
	elif String(hdr_after.get("theme_id", "")).strip_edges() != "":
		set_theme_id(String(hdr_after["theme_id"]))
	else:
		set_theme_id(ThemeData.DEFAULT_ID)
	zzt = LoadTrace.zz(zzt, "valley_session.gd load_valley:3483")
	if _valley_adapter.restored_player_needs_mode != &"":
		set_player_needs_mode(_valley_adapter.restored_player_needs_mode)
	else:
		set_player_needs_mode(needs.mode)

	zzt = LoadTrace.zz(zzt, "valley_session.gd load_valley:3488")
	if m9_world == null or livelihoods == null or m13_session == null or post_m14 == null:
		_rebuild_m9_m11_m13(world_seed)
	zzt = LoadTrace.zz(zzt, "valley_session.gd load_valley:3490")
	if m9_world != null and _valley_adapter.restored_m9_world_json != "":
		var m9r := m9_world.load_json(_valley_adapter.restored_m9_world_json)
		if bool(m9r.get("ok", false)) and m9_spell_bridge != null:
			m9_spell_bridge.bind_m9_world(m9_world)
		elif not bool(m9r.get("ok", false)):
			push_warning("ValleySession.load_valley: m9_world restore failed: %s" % str(m9r))
	zzt = LoadTrace.zz(zzt, "valley_session.gd load_valley:3496")
	if m9_spell_bridge != null and _valley_adapter.restored_m9_bridge_json != "":
		var pbr := RealmRng.parse_json_safe(_valley_adapter.restored_m9_bridge_json)
		if bool(pbr.get("ok", false)):
			m9_spell_bridge.import_state_dict(pbr["value"])
	zzt = LoadTrace.zz(zzt, "valley_session.gd load_valley:3500")
	if livelihoods != null and _valley_adapter.restored_livelihoods_json != "":
		var pliv := RealmRng.parse_json_safe(_valley_adapter.restored_livelihoods_json)
		if bool(pliv.get("ok", false)):
			var lr := livelihoods.import_state_dict(pliv["value"])
			if bool(lr.get("ok", false)):
				livelihoods.needs_disease.needs_sim = needs
				livelihoods.needs_disease.set_mode(player_needs_mode)
	zzt = LoadTrace.zz(zzt, "valley_session.gd load_valley:3507")
	maritime_sim = null
	zzt = LoadTrace.zz(zzt, "valley_session.gd load_valley:3508")
	shipyard_sim = null
	zzt = LoadTrace.zz(zzt, "valley_session.gd load_valley:3509")
	campcraft_sim = null
	zzt = LoadTrace.zz(zzt, "valley_session.gd load_valley:3510")
	gather_sim = null
	zzt = LoadTrace.zz(zzt, "valley_session.gd load_valley:3511")
	election_sim = null
	zzt = LoadTrace.zz(zzt, "valley_session.gd load_valley:3512")
	_staged_maritime_state = _valley_adapter.restored_maritime_state.duplicate(true)
	zzt = LoadTrace.zz(zzt, "valley_session.gd load_valley:3513")
	_staged_shipyard_state = _valley_adapter.restored_shipyard_state.duplicate(true)
	zzt = LoadTrace.zz(zzt, "valley_session.gd load_valley:3514")
	_staged_campcraft_state = _valley_adapter.restored_campcraft_state.duplicate(true)
	zzt = LoadTrace.zz(zzt, "valley_session.gd load_valley:3515")
	_staged_election_state = _valley_adapter.restored_election_state.duplicate(true)
	zzt = LoadTrace.zz(zzt, "valley_session.gd load_valley:3516")
	_staged_gather_state = _valley_adapter.restored_gather_state.duplicate(true)
	zzt = LoadTrace.zz(zzt, "valley_session.gd load_valley:3517")
	var now_t_ld := _current_chronicle_tick()
	zzt = LoadTrace.zz(zzt, "valley_session.gd load_valley:3518")
	for sl_k in valid_slots.keys():
		var sl_i := int(sl_k)
		var pid_i := int(game_session.slots.person_of(sl_i)) if game_session.slots.is_active(sl_i) else (1000 + sl_i)
		if m9_world != null and not (sl_i in m9_world.active_slots()):
			m9_world.on_join_slot(sl_i, pid_i, now_t_ld)
		if livelihoods != null and not livelihoods.has_slot(sl_i):
			livelihoods.on_join_slot(sl_i, pid_i, now_t_ld)
		if m13_session != null and not (sl_i in m13_session.active_slots()):
			m13_session.on_join_slot(sl_i, pid_i, now_t_ld)
		if post_m14 != null and not (sl_i in post_m14.active_slots()):
			post_m14.join_player(sl_i, "Slot_%d" % sl_i, {"person_id": pid_i})

	# WS7: ledger and progression read before their models existed (a fresh session) are applied now; a save
	# without them (older format) keeps the joined defaults. Then every purse mirror adopts the loaded purse.
	zzt = LoadTrace.zz(zzt, "valley_session.gd load_valley:3532")
	var led_err := _ledger_adapter.apply_staged()
	zzt = LoadTrace.zz(zzt, "valley_session.gd load_valley:3533")
	var prog_err := _progress_adapter.apply_staged()
	zzt = LoadTrace.zz(zzt, "valley_session.gd load_valley:3534")
	if led_err != "" or prog_err != "":
		push_warning("ValleySession.load_valley: %s" % (led_err if led_err != "" else prog_err))
	# WS5b: the people, their memories and warrants, the board's proclamations and the M5 director as they were saved.
	zzt = LoadTrace.zz(zzt, "valley_session.gd load_valley:3537")
	var ppl_err := ValleyPeopleSave.apply_staged(self)
	zzt = LoadTrace.zz(zzt, "valley_session.gd load_valley:3538")
	if ppl_err != "":
		push_warning("ValleySession.load_valley: %s" % ppl_err)
	zzt = LoadTrace.zz(zzt, "valley_session.gd load_valley:3540")
	var ext_err := ValleyExtendedSave.apply_staged(self, valid_slots)
	zzt = LoadTrace.zz(zzt, "valley_session.gd load_valley:3541")
	if ext_err != "":
		push_warning("ValleySession.load_valley: %s" % ext_err)
	zzt = LoadTrace.zz(zzt, "valley_session.gd load_valley:3543")
	migrate_gather_flora()  # cloud W ledger: an old save's gathered flora moves into the ledger once
	zzt = LoadTrace.zz(zzt, "valley_session.gd load_valley:3544")
	var ld_ov := _JourneyKnobs.with_resets(_JourneyKnobs.overrides_of(self), rules_before)
	zzt = LoadTrace.zz(zzt, "valley_session.gd load_valley:3545")
	if not ld_ov.is_empty():
		if m9_world != null and m9_world.has_method(&"apply_knobs"):
			m9_world.call(&"apply_knobs", ld_ov)
		if m9_spell_bridge != null and m9_spell_bridge.has_method(&"apply_knobs"):
			m9_spell_bridge.call(&"apply_knobs", ld_ov)
		if livelihoods != null and livelihoods.has_method(&"apply_knobs"):
			livelihoods.call(&"apply_knobs", ld_ov)
		if quest_director != null and quest_director.has_method(&"apply_knobs"):
			quest_director.call(&"apply_knobs", ld_ov)
		if progression != null and progression.companion_party != null and progression.companion_party.has_method(&"apply_knobs"):
			progression.companion_party.call(&"apply_knobs", ld_ov)
		if progression != null and progression.faction_ledger != null and progression.faction_ledger.has_method(&"apply_knobs"):
			progression.faction_ledger.call(&"apply_knobs", ld_ov)
		if audio != null and audio.has_method(&"apply_knobs"):
			audio.call(&"apply_knobs", ld_ov)
		if realm_watch != null and realm_watch.has_method(&"apply_knobs"):
			realm_watch.call(&"apply_knobs", ld_ov)
		if enterprise_hub != null and enterprise_hub.has_method(&"apply_knobs"):
			enterprise_hub.call(&"apply_knobs", ld_ov)
		if post_m14 != null and post_m14.religion != null and post_m14.religion.has_method(&"apply_knobs"):
			post_m14.religion.call(&"apply_knobs", ld_ov)
		if post_m14 != null and post_m14.epoch != null and post_m14.epoch.has_method(&"apply_knobs"):
			post_m14.epoch.call(&"apply_knobs", ld_ov)
		if maritime_sim != null and maritime_sim.has_method(&"apply_knobs"):
			maritime_sim.call(&"apply_knobs", ld_ov)
		if shipyard_sim != null and shipyard_sim.has_method(&"apply_knobs"):
			shipyard_sim.call(&"apply_knobs", ld_ov)
		if lair_sim != null and lair_sim.has_method(&"apply_knobs"):
			lair_sim.call(&"apply_knobs", ld_ov)
		if ecology_sim != null and ecology_sim.has_method(&"apply_knobs"):
			ecology_sim.call(&"apply_knobs", ld_ov)
		if astronomy_sim != null and astronomy_sim.has_method(&"apply_knobs"):
			astronomy_sim.call(&"apply_knobs", ld_ov)
		if boss_sim != null and boss_sim.has_method(&"apply_knobs"):
			boss_sim.call(&"apply_knobs", ld_ov)
		if heist_sim != null and heist_sim.has_method(&"apply_knobs"):
			heist_sim.call(&"apply_knobs", ld_ov)
		if institutions_hub != null and institutions_hub.has_method(&"apply_knobs"):
			institutions_hub.call(&"apply_knobs", ld_ov)
	zzt = LoadTrace.zz(zzt, "valley_session.gd load_valley:3584")
	for sl_k in valid_slots.keys():
		var sl_j := int(sl_k)
		var pid_j := int(game_session.slots.person_of(sl_j)) if game_session.slots.is_active(sl_j) else (1000 + sl_j)
		if progression != null and not progression.has_slot(sl_j):
			_join_progression(sl_j, pid_j, now_t_ld)
		if purse != null:
			purse.bind(surfaces, m9_world.item_ledger if m9_world != null else null, progression)
			_sync_purse_mirrors()
			purse.forget(sl_j)
			purse.adopt(sl_j)
	zzt = LoadTrace.zz(zzt, "valley_session.gd load_valley:3594")
	hub_m8 = null
	zzt = LoadTrace.zz(zzt, "valley_session.gd load_valley:3595")
	hub_cc = null
	zzt = LoadTrace.zz(zzt, "valley_session.gd load_valley:3596")
	hub_notables = null
	zzt = LoadTrace.zz(zzt, "valley_session.gd load_valley:3597")
	hub_political = null

	zzt = LoadTrace.zz(zzt, "valley_session.gd load_valley:3599")
	_wire_live_hooks()

	# Rebuild ValleyMap against live restored Chronicle and structure_states.
	zzt = LoadTrace.zz(zzt, "valley_session.gd load_valley:3602")
	var vm_in := _valley_adapter.restored_valley_map
	zzt = LoadTrace.zz(zzt, "valley_session.gd load_valley:3603")
	if not vm_in.is_empty():
		valley_map.from_dict(vm_in, chronicle, structure_states)
	else:
		valley_map.build_from_chronicle(chronicle, active_settlement_id)
		valley_map.sync_from_chronicle(chronicle, structure_states)

	# Restore persisted WeatherClimateSim state + override (or resync cleanly for legacy saves).
	zzt = LoadTrace.zz(zzt, "valley_session.gd load_valley:3610")
	if weather_sim == null:
		weather_sim = WeatherClimateSim.new(world_seed, active_hamlet_biome(), now_t_ld, true)
	zzt = LoadTrace.zz(zzt, "valley_session.gd load_valley:3612")
	if not _valley_adapter.restored_weather_state.is_empty():
		weather_sim.import_state_dict(_valley_adapter.restored_weather_state, true)
		weather_override_state = _valley_adapter.restored_weather_override
	else:
		weather_override_state = ""
		weather_sim.world_seed = world_seed
		sync_weather_to_world("", now_t_ld, false)
	zzt = LoadTrace.zz(zzt, "valley_session.gd load_valley:3619")
	if not ld_ov.is_empty() and weather_sim != null and weather_sim.has_method(&"apply_knobs"):
		var w_ov := ld_ov.duplicate()
		if not _valley_adapter.restored_weather_state.is_empty():
			w_ov.erase("time.start_season")     # cloud WE: the season a journey began in is no season to go back to on every load
		weather_sim.call(&"apply_knobs", w_ov)

	zzt = LoadTrace.zz(zzt, "valley_session.gd load_valley:3625")
	_econ_adapter.clear_staged_load()
	zzt = LoadTrace.zz(zzt, "valley_session.gd load_valley:3626")
	_valley_adapter.clear_staged_load()
	zzt = LoadTrace.zz(zzt, "valley_session.gd load_valley:3627")
	site_dungeon_roster = {}
	zzt = LoadTrace.zz(zzt, "valley_session.gd load_valley:3628")
	_site_dungeon_hooks_surfaced = {}

	zzt = LoadTrace.zz(zzt, "valley_session.gd load_valley:3630")
	var chunk_tags: Array[String] = []
	zzt = LoadTrace.zz(zzt, "valley_session.gd load_valley:3631")
	for ch_v in env.get("chunks", []):
		if ch_v is Dictionary:
			chunk_tags.append(String((ch_v as Dictionary).get("tag", "")))
	zzt = LoadTrace.zz(zzt, "valley_session.gd load_valley:3634")
	return {
		"ok": true,
		"path": String(res.get("path", save_path)),
		"recovered_from_backup": bool(res.get("recovered_from_backup", false)),
		"format_version": int(env.get("format_version", SaveGame.FORMAT_VERSION)),
		"theme_id": theme_id,
		"chunks": chunk_tags,
		"chronicle_state_hash": String(chronicle.call(&"state_hash")),
		"tick": int(chronicle.call(&"get_tick")),
		"date": String(chronicle.call(&"get_date")),
		"envelope": env,
	}


## Site dungeons (docs/slice/site-dungeons/WIRING.md items 1-4): resolves all 6 `dungeon.*` knobs from the
## session's config overrides and builds (or returns the cached) SiteDungeonRoster from Chronicle's live
## `get_sites()` rows or an explicit `region_plan`. Pure headless; zero 3D or rendering state.
func ensure_site_dungeon_roster(region_plan: Dictionary = {}, force_rebuild: bool = false) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if not force_rebuild and not site_dungeon_roster.is_empty() and region_plan.is_empty():
		SiteKept.lay(self, site_dungeon_roster)                          # a site entered since keeps the plan it has
		return SiteAfterLive.overlay_roster(self, site_dungeon_roster)   # cloud DB life after: plans as they stand now
	zzt = LoadTrace.zz(zzt, "valley_session.gd ensure_site_dungeon_roster:3655")
	var ov := _JourneyKnobs.overrides_of(self)
	zzt = LoadTrace.zz(zzt, "valley_session.gd ensure_site_dungeon_roster:3656")
	var knobs := DungeonRoster.resolve_knobs(ov)
	zzt = LoadTrace.zz(zzt, "valley_session.gd ensure_site_dungeon_roster:3657")
	if not region_plan.is_empty():
		site_dungeon_roster = SitePlansAhead.take(region_plan, knobs, ov)
		SiteKept.lay(self, site_dungeon_roster)
		return SiteAfterLive.overlay_roster(self, site_dungeon_roster)
	zzt = LoadTrace.zz(zzt, "valley_session.gd ensure_site_dungeon_roster:3661")
	if chronicle != null and chronicle.has_method(&"get_sites"):
		var world := {}
		if chronicle.has_method(&"get_realms"):
			world["realms"] = chronicle.call(&"get_realms")
		if chronicle.has_method(&"get_settlements"):
			world["settlements"] = chronicle.call(&"get_settlements")
		if chronicle.has_method(&"get_year"):
			world["year"] = int(chronicle.call(&"get_year"))
		site_dungeon_roster = SiteDungeonRoster.from_chronicle(chronicle, knobs, world, ov)
	zzt = LoadTrace.zz(zzt, "valley_session.gd ensure_site_dungeon_roster:3670")
	SiteKept.lay(self, site_dungeon_roster)
	zzt = LoadTrace.zz(zzt, "valley_session.gd ensure_site_dungeon_roster:3671")
	return SiteAfterLive.overlay_roster(self, site_dungeon_roster)


## Returns SiteDungeonStory.hooks(plan, near) for `site_id`, or {} if not in the active roster.
func site_dungeon_hooks(site_id: String, region_plan: Dictionary = {}) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var roster := ensure_site_dungeon_roster(region_plan)
	zzt = LoadTrace.zz(zzt, "valley_session.gd site_dungeon_hooks:3677")
	var plans: Dictionary = roster.get("plans_by_site_id", {})
	zzt = LoadTrace.zz(zzt, "valley_session.gd site_dungeon_hooks:3678")
	if not plans.has(site_id):
		return {}
	zzt = LoadTrace.zz(zzt, "valley_session.gd site_dungeon_hooks:3680")
	var near: Dictionary = (roster.get("near_by_site_id", {}) as Dictionary).get(site_id, {})
	zzt = LoadTrace.zz(zzt, "valley_session.gd site_dungeon_hooks:3681")
	return SiteDungeonStory.hooks(plans[site_id], near, _JourneyKnobs.overrides_of(self))


## Pushes simmer notices for every roster dungeon linked to a settlement into `player_slot`'s NoticeFeed
## (WIRING.md item 3). Deduplicated per `(player_slot, site_id)` so repeated calls never spam duplicates.
func surface_site_dungeon_hooks(player_slot: int, region_plan: Dictionary = {}) -> int:
	var zzt := Time.get_ticks_usec()
	var roster := ensure_site_dungeon_roster(region_plan)
	zzt = LoadTrace.zz(zzt, "valley_session.gd surface_site_dungeon_hooks:3688")
	if notice_feed == null or not notice_feed.has_slot(player_slot):
		return 0
	zzt = LoadTrace.zz(zzt, "valley_session.gd surface_site_dungeon_hooks:3690")
	var plans: Dictionary = roster.get("plans_by_site_id", {})
	zzt = LoadTrace.zz(zzt, "valley_session.gd surface_site_dungeon_hooks:3691")
	var nears: Dictionary = roster.get("near_by_site_id", {})
	zzt = LoadTrace.zz(zzt, "valley_session.gd surface_site_dungeon_hooks:3692")
	var ids: Array = plans.keys()
	zzt = LoadTrace.zz(zzt, "valley_session.gd surface_site_dungeon_hooks:3693")
	ids.sort()
	zzt = LoadTrace.zz(zzt, "valley_session.gd surface_site_dungeon_hooks:3694")
	var now_tick := _current_chronicle_tick()
	zzt = LoadTrace.zz(zzt, "valley_session.gd surface_site_dungeon_hooks:3695")
	var p_setl := int(slot_locations.get(player_slot, active_settlement_id))
	zzt = LoadTrace.zz(zzt, "valley_session.gd surface_site_dungeon_hooks:3696")
	var pushed := 0
	zzt = LoadTrace.zz(zzt, "valley_session.gd surface_site_dungeon_hooks:3697")
	for id_v: Variant in ids:
		var sid := String(id_v)
		var dedup_key := "%d:%s" % [player_slot, sid]
		if _site_dungeon_hooks_surfaced.has(dedup_key):
			continue
		var h := SiteDungeonStory.hooks(plans[sid], nears.get(sid, {}), _JourneyKnobs.overrides_of(self))
		if int(h.get("settlement_id", 0)) == 0:
			continue
		var notice_rec: Dictionary = h.get("notice", {})
		var c: Dictionary = (notice_rec.get("ctx", {}) as Dictionary).duplicate(true)
		c["tick"] = now_tick
		c["now_ms"] = now_tick * 1000
		c["event_id"] = int((sid.hash() & 0x7FFFFFFF) ^ now_tick)
		c["player_settlement_id"] = p_setl
		c["in_settlement"] = p_setl == int(h.get("settlement_id", 0))
		notice_feed.push_situation(
			player_slot,
			String(notice_rec.get("situation_kind", "threat")),
			String(notice_rec.get("stage", "simmer")),
			c
		)
		_site_dungeon_hooks_surfaced[dedup_key] = true
		pushed += 1
	zzt = LoadTrace.zz(zzt, "valley_session.gd surface_site_dungeon_hooks:3720")
	return pushed


func _emit_site_dungeon_hook_records(player_slot: int, records: Array, site_id: String, salt: int = 0) -> int:
	var zzt := Time.get_ticks_usec()
	var dispatched := 0
	zzt = LoadTrace.zz(zzt, "valley_session.gd _emit_site_dungeon_hook_records:3725")
	var now_tick := _current_chronicle_tick()
	zzt = LoadTrace.zz(zzt, "valley_session.gd _emit_site_dungeon_hook_records:3726")
	var p_setl := int(slot_locations.get(player_slot, active_settlement_id))
	zzt = LoadTrace.zz(zzt, "valley_session.gd _emit_site_dungeon_hook_records:3727")
	var idx := 0
	zzt = LoadTrace.zz(zzt, "valley_session.gd _emit_site_dungeon_hook_records:3728")
	for rec_v: Variant in records:
		if not (rec_v is Dictionary):
			continue
		var rec: Dictionary = rec_v
		if rec.has("op") and String(rec["op"]) == "add_journal":
			if surfaces != null and surfaces.has_player(player_slot):
				var args: Dictionary = (rec.get("args", {}) as Dictionary).duplicate(true)
				if surfaces.submit(player_slot, &"add_journal", args) == "":
					surfaces.flush()
					dispatched += 1
		elif rec.has("call") and notice_feed != null and notice_feed.has_slot(player_slot):
			var c: Dictionary = (rec.get("ctx", {}) as Dictionary).duplicate(true)
			c["tick"] = now_tick
			c["now_ms"] = now_tick * 1000
			c["event_id"] = int(((site_id.hash() ^ (salt * 31) ^ idx) & 0x7FFFFFFF) ^ now_tick)
			c["player_settlement_id"] = p_setl
			c["witnessed"] = true
			var fn_name := String(rec["call"])
			if fn_name == "push_event":
				notice_feed.push_event(player_slot, String(rec.get("kind", "")), c)
				dispatched += 1
			elif fn_name == "push_deed":
				notice_feed.push_deed(player_slot, String(rec.get("kind", "")), c)
				dispatched += 1
			elif fn_name == "push_situation":
				notice_feed.push_situation(player_slot, String(rec.get("situation_kind", "threat")), String(rec.get("stage", "closed")), c)
				dispatched += 1
		idx += 1
	zzt = LoadTrace.zz(zzt, "valley_session.gd _emit_site_dungeon_hook_records:3756")
	return dispatched


## Applies a site-dungeon gameplay mutation for `player_slot` on `SiteDungeonSave` and fires the matching
## `SiteDungeonStory.hooks` notices, deeds, and journal entries (WIRING.md item 4). Pure backend; zero 3D.
func record_site_dungeon_progress(
	player_slot: int,
	site_id: String,
	action: String,
	arg: Variant = "",
	region_plan: Dictionary = {}
) -> Dictionary:
	var save := SiteDungeonSave.of(self)
	if save == null:
		return {"ok": false, "first": false, "events": [], "hooks_fired": 0, "error": "SiteDungeonSave unavailable"}
	var roster := ensure_site_dungeon_roster(region_plan)
	var plans: Dictionary = roster.get("plans_by_site_id", {})
	var plan: Dictionary = plans.get(site_id, {})
	var near: Dictionary = (roster.get("near_by_site_id", {}) as Dictionary).get(site_id, {})
	if plan.is_empty():             # cloud DB: the barrow every journey has stands on no roster
		plan = DbBarrow.plan_in(self, site_id)
		near = DbBarrow.near_in(self) if not plan.is_empty() else near
	var res: Dictionary
	match action:
		"take_errand":
			res = save.set_stage(player_slot, site_id, "open")
		"take_key":
			res = save.take_key(player_slot, site_id, String(arg))
		"open_lock":
			res = save.open_lock(player_slot, site_id, String(arg))
		"find_secret":
			res = save.find_secret(player_slot, site_id, String(arg))
		"open_shortcut":
			res = save.open_shortcut(player_slot, site_id)
		"open_oneway":
			res = save.open_oneway(player_slot, site_id, String(arg))
		"spring_trap":
			res = save.spring_trap(site_id, String(arg))
		"loot_reward":
			res = save.loot_reward(player_slot, site_id, String(arg), plan)
		"slay":
			res = save.slay(player_slot, site_id, String(arg), plan)
		"visit_level":
			res = save.visit_level(player_slot, site_id, int(arg))
		"read_clue":   # cloud S: a clue, mark or lore note read (SiteLive)
			res = save.read_clue(player_slot, site_id, String(arg))
		"solve_puzzle", "skip_puzzle":   # cloud S: a puzzle solved, or skipped at its price (SiteLive)
			res = save.solve_puzzle(site_id, String(arg), action == "skip_puzzle")
		"puzzle_mark":   # how a puzzle worked by hand stands (SitePuzzleStage)
			res = save.mark_puzzle(site_id, String(arg))
		"delve_supply", "delve_fall":   # cloud DB: a delve setting's supplies found, a fall below survived (DelveRecord)
			res = DelveRecord.apply(save, player_slot, site_id, action, arg)
		"boss_learn":   # cloud DB: the boss's weakness learnt (rumour, book, survivor) by this player
			res = save.learn_boss(player_slot, site_id, String(arg))
		"boss_end":     # cloud DB: the boss settled another way (DbBossEnd: coin, deed, journal)
			res = DbBossEnd.apply(self, save, player_slot, site_id, String(arg), plan, near)
		"boss_phase":   # cloud DB: the phase a fight now on has come to, for a save made in it (0: he left it)
			res = save.set_boss_phase(site_id, String(arg).to_int())
		"trophy_lay", "trophy_take":   # cloud DB: the one thing on the slain boss, left there and taken by hand (SiteTrophy)
			res = SiteTrophy.apply(self, save, player_slot, site_id, action, String(arg), plan, near)
		"post":         # cloud DB: a price paid or pried past, a rest taken, what a den asked settled (SitePostsSave)
			res = SitePostsSave.apply(self, save, player_slot, site_id, String(arg), plan, near)
		_:
			return {"ok": false, "first": false, "events": [], "hooks_fired": 0, "error": "unknown action: %s" % action}

	var hooks_fired := 0
	if bool(res.get("ok", false)) and not plan.is_empty():
		var h := SiteDungeonStory.hooks(plan, near, _JourneyKnobs.overrides_of(self))
		if action == "take_errand" and bool(res.get("first", false)):
			var j_open: Variant = (h.get("journal", {}) as Dictionary).get("open", null)
			if j_open is Dictionary:
				hooks_fired += _emit_site_dungeon_hook_records(player_slot, [j_open], site_id, 1)
		var deeds_map: Dictionary = h.get("deeds", {})
		var ev_salt := 10
		for ev_v: Variant in res.get("events", []):
			var ev := String(ev_v)
			var deed_key := ""
			if ev == "boss_slain":
				deed_key = "boss_slain"
			elif ev == "cleared":
				deed_key = "dungeon_cleared"
				save.set_stage(player_slot, site_id, "done")
			elif ev == "looted":
				deed_key = "dungeon_looted"
			elif ev == "secret_found":
				deed_key = "secret_found"
			if deed_key != "" and deeds_map.has(deed_key):
				hooks_fired += _emit_site_dungeon_hook_records(player_slot, deeds_map[deed_key], site_id, ev_salt)
			ev_salt += 1
	if action == "delve_fall" and not plan.is_empty():
		hooks_fired += DelveRecord.after(self, player_slot, site_id, plan, near, res, arg)   # cloud DB: the fall remembered

	if bool(res.get("ok", false)):
		hooks_fired += DbBossEnd.on_events(self, player_slot, site_id, res.get("events", []), plan, near)   # cloud DB
	var out_sd := {
		"ok": bool(res.get("ok", false)),
		"first": bool(res.get("first", false)),
		"events": (res.get("events", []) as Array).duplicate(),
		"hooks_fired": hooks_fired,
		"site_id": site_id,
		"action": action,
	}
	if res.has("why"):
		out_sd["why"] = String(res.why)   # cloud DB: why a boss ending was refused
	if res.has("post"):
		out_sd["post"] = (res.post as Dictionary).duplicate()   # cloud DB: what was left as a price
	var sd_loot := SiteLoot.after_progress(self, player_slot, site_id, action, arg, plan, res)   # cloud DB loot (docs/cloud/db/LOOT.md)
	if not sd_loot.is_empty():
		out_sd["loot"] = sd_loot
	if not sd_loot.is_empty():
		DbBossEnd.on_finds(self, player_slot, sd_loot)   # cloud DB bosses: a book found that teaches a boss's weakness
	var sd_rip: Dictionary = _CausalRipples.after_site_dungeon(self, player_slot, site_id, action, arg, out_sd)
	if not (sd_rip.get("ripples", []) as Array).is_empty():
		out_sd["causal_ripples"] = (sd_rip["ripples"] as Array).duplicate()
	var sd_after := SiteAfterLive.on_progress(self, site_id, action, out_sd)   # cloud DB life after
	if not sd_after.is_empty():
		out_sd["site_after"] = sd_after
	return out_sd


static func _default_structure_state() -> Dictionary:
	var zzt := Time.get_ticks_usec()
	return {
		"granary_burned": false,
		"granary_condition": 100,
		"granary_resupplied": false,
		"bandits_cleared": false,
		"caravan_raided": false,
		"caravan_escorted": false,
		"burn_tick": -1,
	}


static func _normalized_structure_state(raw: Variant) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var out := _default_structure_state()
	zzt = LoadTrace.zz(zzt, "valley_session.gd _normalized_structure_state:3890")
	if raw is Dictionary:
		var d: Dictionary = raw
		for k: String in _STRUCT_BOOL_KEYS:
			if d.has(k):
				out[k] = bool(d[k])
		for k: String in _STRUCT_INT_KEYS:
			if d.has(k):
				out[k] = int(d[k])
		out["granary_condition"] = clampi(int(out["granary_condition"]), 0, 100)
	zzt = LoadTrace.zz(zzt, "valley_session.gd _normalized_structure_state:3899")
	return out


static func _is_num(v: Variant) -> bool:
	var zzt := Time.get_ticks_usec()
	return (not (v is bool)) and (v is int or v is float) and is_finite(float(v))


static func _is_int_keyed(d: Variant) -> bool:
	var zzt := Time.get_ticks_usec()
	if not (d is Dictionary):
		return false
	zzt = LoadTrace.zz(zzt, "valley_session.gd _is_int_keyed:3909")
	for k in (d as Dictionary):
		if not str(k).is_valid_int():
			return false
	zzt = LoadTrace.zz(zzt, "valley_session.gd _is_int_keyed:3912")
	return true


# ==============================================================================
# SaveGame Chunk Adapters (TRVL = Valley State, ECON = ValleySurfaces)
# Strictly validate untrusted payloads before mutating live session state.
# ==============================================================================

class _ValleyStateSaveAdapter extends RefCounted:
	const SCHEMA_VERSION := 1
	var _session: ValleySession
	var restored_valley_map: Dictionary = {}
	var restored_shared := false
	var restored_theme_id: String = ""
	var restored_player_needs_mode: StringName = &""
	var restored_weather_state: Dictionary = {}
	var restored_weather_override: String = ""
	var restored_m9_world_json: String = ""
	var restored_m9_bridge_json: String = ""
	var restored_livelihoods_json: String = ""
	var restored_maritime_state: Dictionary = {}
	var restored_shipyard_state: Dictionary = {}
	var restored_campcraft_state: Dictionary = {}
	var restored_election_state: Dictionary = {}
	var restored_gather_state: Dictionary = {}

	func _init(session: ValleySession) -> void:
		_session = session

	func save_chunk_tag() -> String:
		return "TRVL"

	func save_chunk_scope() -> String:
		return "mixed"

	func begin_staged_load() -> void:
		restored_valley_map = {}
		restored_shared = false
		restored_theme_id = ""
		restored_player_needs_mode = &""
		restored_weather_state = {}
		restored_weather_override = ""
		restored_m9_world_json = ""
		restored_m9_bridge_json = ""
		restored_livelihoods_json = ""
		restored_maritime_state = {}
		restored_shipyard_state = {}
		restored_campcraft_state = {}
		restored_election_state = {}
		restored_gather_state = {}

	func clear_staged_load() -> void:
		restored_valley_map = {}
		restored_theme_id = ""
		restored_player_needs_mode = &""
		restored_weather_state = {}
		restored_weather_override = ""
		restored_m9_world_json = ""
		restored_m9_bridge_json = ""
		restored_livelihoods_json = ""
		restored_maritime_state = {}
		restored_shipyard_state = {}
		restored_campcraft_state = {}
		restored_election_state = {}
		restored_gather_state = {}

	func save_shared_dict() -> Dictionary:
		var st_ser := {}
		var st_keys := _session.structure_states.keys()
		st_keys.sort()
		for sid in st_keys:
			st_ser[str(int(sid))] = (_session.structure_states[sid] as Dictionary).duplicate(true)
		var vh_ser := {}
		var vh_keys := _session.voxel_hashes.keys()
		vh_keys.sort()
		for sid in vh_keys:
			vh_ser[str(int(sid))] = String(_session.voxel_hashes[sid])
		var out := {
			"schema_version": SCHEMA_VERSION,
			"theme_id": _session.theme_id,
			"player_needs_mode": String(_session.player_needs_mode),
			"weather_override": _session.weather_override_state,
			"preset_name": _session.preset_name,
			"world_seed": _session.world_seed,
			"home_land_seed": _session.home_land_seed,
			"home_land_rev": _session.home_land_rev,
			RegionSwitch.KEY: _session.country_rev,
			"ground_rev": _session.ground_rev,
			"country_shape": RegionDesign.VERSION,
			"plants_rev": _session.plants_rev,
			"jump_in_year": _session.jump_in_year,
			"active_settlement_id": _session.active_settlement_id,
			"structure_states": st_ser,
			"deed_history": _session.deed_history.duplicate(true),
			"voxel_hashes": vh_ser,
			"voxel_summary": _session.last_voxel_state_summary.duplicate(true),
			"valley_map": _session.valley_map.to_dict(),
		}
		if _session.lands_told:                # a journey from before the word goes on without it
			out["home_land"] = _session.home_land
		if not _session.kept_places.is_empty():
			out["kept_places"] = KeptPlaces.to_save(_session.kept_places)
		if _session.site_plans_rev < 2:
			out["site_plans_rev"] = _session.site_plans_rev
		if _session.rules_kept:
			out["own_rules"] = _session.own_rules.duplicate(true)
		if not _session.pack_preset.is_empty():
			out["pack_preset"] = _session.pack_preset.duplicate(true)
		if not CultureRegistry.record().is_empty():
			out["pack_peoples"] = CultureRegistry.record()
		if _session.weather_sim != null:
			out["weather_state"] = _session.weather_sim.export_state_dict(true)
		if _session.m9_world != null and not _session.m9_world.active_slots().is_empty():
			out["m9_world_json"] = RealmRng.json_text(_session.m9_world.to_dict(true))
		if _session.m9_spell_bridge != null:
			out["m9_bridge_json"] = RealmRng.json_text(_session.m9_spell_bridge.export_state_dict())
		if _session.livelihoods != null and not _session.livelihoods.slot_ids().is_empty():
			out["livelihoods_json"] = RealmRng.json_text(_session.livelihoods.export_state_dict())
		if _session.maritime_sim != null:
			out["maritime_state"] = _session.maritime_sim.export_state_dict(true)
		elif not _session._staged_maritime_state.is_empty():
			out["maritime_state"] = _session._staged_maritime_state.duplicate(true)
		if _session.shipyard_sim != null:
			out["shipyard_state"] = _session.shipyard_sim.export_state_dict(true)
		elif not _session._staged_shipyard_state.is_empty():
			out["shipyard_state"] = _session._staged_shipyard_state.duplicate(true)
		if _session.campcraft_sim != null:
			out["campcraft_state"] = _session.campcraft_sim.export_state_dict()
		elif not _session._staged_campcraft_state.is_empty():
			out["campcraft_state"] = _session._staged_campcraft_state.duplicate(true)
		if _session.election_sim != null:
			out["election_state"] = _session.election_sim.export_state_dict()
		elif not _session._staged_election_state.is_empty():
			out["election_state"] = _session._staged_election_state.duplicate(true)
		if _session.gather_sim != null:
			var g_ser := {}
			for g_sl: Variant in _session.gather_sim.ledgers_by_slot.keys():
				g_ser[str(int(g_sl))] = _session.gather_sim.to_gath_slot_dict(int(g_sl))
			if not g_ser.is_empty():
				out["gather_state"] = g_ser
		elif not _session._staged_gather_state.is_empty():
			out["gather_state"] = _session._staged_gather_state.duplicate(true)
		if not _session.journey.is_empty():
			out["journey"] = _session.journey.duplicate(true)
		return out

	func to_dict(slot: int) -> Dictionary:
		var out := {
			"schema_version": SCHEMA_VERSION,
			"settlement_id": int(_session.slot_locations.get(slot, _session.active_settlement_id)),
		}
		var th: Array = _session.travel_history_by_slot.get(slot, [])
		if not th.is_empty():
			out["travel_history"] = th.duplicate(true)
		return out

	func load_shared_dict(raw: Variant) -> Dictionary:
		var err := _validate_shared(raw)
		if err != "":
			return {"ok": false, "error": err}
		var vs: Dictionary = raw
		if vs.has("theme_id") and String(vs["theme_id"]).strip_edges() != "":
			restored_theme_id = String(vs["theme_id"]).strip_edges().to_lower()
			_session.theme_id = restored_theme_id
		else:
			restored_theme_id = ""
		if vs.has("player_needs_mode") and String(vs["player_needs_mode"]).strip_edges() != "":
			restored_player_needs_mode = StringName(String(vs["player_needs_mode"]).strip_edges().to_lower())
			_session.player_needs_mode = restored_player_needs_mode
		else:
			restored_player_needs_mode = &""
		_session.preset_name = String(vs.get("preset_name", _session.preset_name))
		# A save from before the rules were kept (every published one) plays on by the rules it had: none of its preset's.
		_session.rules_kept = vs.has("own_rules")
		_session.own_rules = (vs.get("own_rules", {}) as Dictionary).duplicate(true)
		_session.pack_preset = (vs.get("pack_preset", {}) as Dictionary).duplicate(true)
		PackPresets.keep(_session.preset_name, _session.pack_preset)
		_session.world_seed = int(vs.get("world_seed", _session.world_seed))
		_session.site_plans_rev = SiteKept.rev_of(vs)
		_session.home_land_seed = int(vs.get("home_land_seed", _session.world_seed))
		_session.country_rev = int(vs.get(RegionSwitch.KEY, RegionSwitch.UNSAID))
		_session.home_land = HomeLandT.known(String(vs.get("home_land", "")))
		_session.lands_told = vs.has("home_land")
		_session.saved_ground_rev = int(vs.get("ground_rev", 0))
		_session.saved_country_shape = int(vs.get("country_shape", RegionDesign.FIRST_KEPT))
		_session.plants_rev = int(vs.get("plants_rev", 0))
		_session.kept_places = KeptPlaces.from_save(vs.get("kept_places"))
		_session.home_land_rev = int(vs.get("home_land_rev", _session.saved_ground_rev))
		restored_shared = true
		_session.jump_in_year = int(vs.get("jump_in_year", _session.jump_in_year))
		_session.active_settlement_id = int(vs.get("active_settlement_id", _session.active_settlement_id))

		_session.slot_locations.clear()
		_session.travel_history_by_slot.clear()
		_session.structure_states.clear()
		var st_in: Dictionary = vs.get("structure_states", {})
		for k in st_in:
			_session.structure_states[String(k).to_int()] = ValleySession._normalized_structure_state(st_in[k])
		_session.deed_history.clear()
		for dh in vs.get("deed_history", []):
			if dh is Dictionary:
				_session.deed_history.append((dh as Dictionary).duplicate(true))
		_session.voxel_hashes.clear()
		var vh_in: Dictionary = vs.get("voxel_hashes", {})
		for k in vh_in:
			_session.voxel_hashes[String(k).to_int()] = String(vh_in[k])
		_session.last_voxel_state_summary = (vs.get("voxel_summary", {}) as Dictionary).duplicate(true)
		restored_valley_map = (vs.get("valley_map", {}) as Dictionary).duplicate(true)
		if vs.has("weather_override") and vs["weather_override"] is String:
			restored_weather_override = String(vs["weather_override"]).strip_edges().to_lower()
		else:
			restored_weather_override = ""
		if vs.has("weather_state") and vs["weather_state"] is Dictionary:
			restored_weather_state = (vs["weather_state"] as Dictionary).duplicate(true)
		else:
			restored_weather_state = {}
		if vs.has("m9_world_json") and vs["m9_world_json"] is String:
			restored_m9_world_json = String(vs["m9_world_json"])
		else:
			restored_m9_world_json = ""
		if vs.has("m9_bridge_json") and vs["m9_bridge_json"] is String:
			restored_m9_bridge_json = String(vs["m9_bridge_json"])
		else:
			restored_m9_bridge_json = ""
		if vs.has("livelihoods_json") and vs["livelihoods_json"] is String:
			restored_livelihoods_json = String(vs["livelihoods_json"])
		else:
			restored_livelihoods_json = ""
		if vs.has("maritime_state") and vs["maritime_state"] is Dictionary:
			restored_maritime_state = (vs["maritime_state"] as Dictionary).duplicate(true)
		else:
			restored_maritime_state = {}
		if vs.has("shipyard_state") and vs["shipyard_state"] is Dictionary:
			restored_shipyard_state = (vs["shipyard_state"] as Dictionary).duplicate(true)
		else:
			restored_shipyard_state = {}
		restored_campcraft_state = (vs["campcraft_state"] as Dictionary).duplicate(true) if (vs.has("campcraft_state") and vs["campcraft_state"] is Dictionary) else {}
		restored_election_state = (vs["election_state"] as Dictionary).duplicate(true) if (vs.has("election_state") and vs["election_state"] is Dictionary) else {}
		restored_gather_state = (vs["gather_state"] as Dictionary).duplicate(true) if (vs.has("gather_state") and vs["gather_state"] is Dictionary) else {}
		_session.journey = (vs["journey"] as Dictionary).duplicate(true) if vs.get("journey") is Dictionary else {}
		var cerr := CreatorRules.load_journey(_session.journey)  # b-classes: the creator chunk, byte-exact
		if cerr != "":
			return {"ok": false, "error": cerr}
		return {"ok": true, "error": ""}

	func from_dict(slot: int, raw: Variant) -> Dictionary:
		if slot < 0 or slot >= SaveGame.SHARED_SECTION:
			return {"ok": false, "error": "TRVL invalid slot %d" % slot}
		if not (raw is Dictionary):
			return {"ok": false, "error": "TRVL slot %d must be a Dictionary" % slot}
		var d: Dictionary = raw
		if not d.has("schema_version") or not ValleySession._is_num(d["schema_version"]) or int(d["schema_version"]) != SCHEMA_VERSION:
			return {"ok": false, "error": "TRVL slot %d unsupported schema_version" % slot}
		if not d.has("settlement_id") or not ValleySession._is_num(d["settlement_id"]):
			return {"ok": false, "error": "TRVL slot %d missing numeric settlement_id" % slot}
		_session.slot_locations[slot] = int(d["settlement_id"])
		if d.has("travel_history") and d["travel_history"] is Array:
			var clean_th: Array = []
			for row_v: Variant in (d["travel_history"] as Array):
				if row_v is Dictionary:
					clean_th.append((row_v as Dictionary).duplicate(true))
			_session.travel_history_by_slot[slot] = clean_th
		else:
			_session.travel_history_by_slot.erase(slot)
		return {"ok": true, "error": ""}

	static func _validate_shared(raw: Variant) -> String:
		if not (raw is Dictionary):
			return "TRVL shared section must be a Dictionary"
		var vs: Dictionary = raw
		if not vs.has("schema_version") or not ValleySession._is_num(vs["schema_version"]) or int(vs["schema_version"]) != SCHEMA_VERSION:
			return "TRVL unsupported schema_version"
		if vs.has("theme_id") and not (vs["theme_id"] is String):
			return "TRVL.theme_id must be a String"
		if vs.has("player_needs_mode"):
			if not (vs["player_needs_mode"] is String):
				return "TRVL.player_needs_mode must be a String"
			var pnm := String(vs["player_needs_mode"]).strip_edges().to_lower()
			if pnm != "" and not (pnm in ["off", "wet_cold", "full"]):
				return "TRVL.player_needs_mode invalid value '%s'" % pnm
		if vs.has("weather_override"):
			if not (vs["weather_override"] is String):
				return "TRVL.weather_override must be a String"
			var wo := String(vs["weather_override"]).strip_edges().to_lower()
			if wo != "" and not (wo in WeatherClimateSim.WEATHER_STATES):
				return "TRVL.weather_override invalid value '%s'" % wo
		if vs.has("weather_state"):
			if not (vs["weather_state"] is Dictionary):
				return "TRVL.weather_state must be a Dictionary"
			var wchk := WeatherClimateSim.new(1, "temperate_meadow", 0, false).import_state_dict(vs["weather_state"], true)
			if not bool(wchk.get("ok", false)):
				return "TRVL.weather_state invalid: %s" % String(wchk.get("error", "bad_weather"))
		if vs.has("m9_world_json"):
			if not (vs["m9_world_json"] is String):
				return "TRVL.m9_world_json must be a String"
			var pm9 := RealmRng.parse_json_safe(String(vs["m9_world_json"]))
			if not bool(pm9.get("ok", false)) or not (pm9.get("value") is Dictionary):
				return "TRVL.m9_world_json invalid JSON"
			if String((pm9["value"] as Dictionary).get("format", "")) != M9WorldState.SCHEMA_FORMAT:
				return "TRVL.m9_world_json invalid format"
		if vs.has("m9_bridge_json"):
			if not (vs["m9_bridge_json"] is String):
				return "TRVL.m9_bridge_json must be a String"
			var pbr2 := RealmRng.parse_json_safe(String(vs["m9_bridge_json"]))
			if not bool(pbr2.get("ok", false)):
				return "TRVL.m9_bridge_json invalid JSON"
			var bchk := _M9Bridge.new(1).import_state_dict(pbr2["value"])
			if not bool(bchk.get("ok", false)):
				return "TRVL.m9_bridge_json invalid: %s" % String(bchk.get("error", "bad_bridge"))
		if vs.has("livelihoods_json"):
			if not (vs["livelihoods_json"] is String):
				return "TRVL.livelihoods_json must be a String"
			var pl2 := RealmRng.parse_json_safe(String(vs["livelihoods_json"]))
			if not bool(pl2.get("ok", false)) or not (pl2.get("value") is Dictionary):
				return "TRVL.livelihoods_json invalid JSON"
		if vs.has("maritime_state"):
			if not (vs["maritime_state"] is Dictionary):
				return "TRVL.maritime_state must be a Dictionary"
			var mchk := MaritimeShippingSim.new(1, 0).import_state_dict(vs["maritime_state"], true)
			if not bool(mchk.get("ok", false)):
				return "TRVL.maritime_state invalid: %s" % String(mchk.get("error", "bad_maritime"))
		if vs.has("shipyard_state"):
			if not (vs["shipyard_state"] is Dictionary):
				return "TRVL.shipyard_state must be a Dictionary"
			var schk := ShipyardArmadaSim.new(1, 0, 100).import_state_dict(vs["shipyard_state"], true)
			if not bool(schk.get("ok", false)):
				return "TRVL.shipyard_state invalid: %s" % String(schk.get("error", "bad_shipyard"))
		if vs.has("campcraft_state"):
			if not (vs["campcraft_state"] is Dictionary):
				return "TRVL.campcraft_state must be a Dictionary"
			var enc_cc: Variant = RealmRng.encode_json_safe(vs["campcraft_state"], true)
			if not (enc_cc is Dictionary):
				return "TRVL.campcraft_state encode failed"
			var cchk := CampcraftHearthSim.new(1).import_state_dict_checked(enc_cc as Dictionary)
			if not bool(cchk.get("ok", false)):
				return "TRVL.campcraft_state invalid: %s" % String(cchk.get("error", "bad_campcraft"))
		if vs.has("election_state"):
			if not (vs["election_state"] is Dictionary):
				return "TRVL.election_state must be a Dictionary"
			var es: Dictionary = vs["election_state"]
			if not ValleySession._is_num(es.get("schema_version", -1)) or int(es["schema_version"]) != ElectionCampaignSim.SCHEMA_VERSION:
				return "TRVL.election_state unsupported schema_version"
			if not (es.get("campaigns") is Dictionary) or not (es.get("slot_ledgers") is Dictionary):
				return "TRVL.election_state malformed campaigns/slot_ledgers"
		if vs.has("gather_state"):
			if not ValleySession._is_int_keyed(vs["gather_state"]):
				return "TRVL.gather_state must be an int-keyed Dictionary"
			for gk in (vs["gather_state"] as Dictionary):
				var gr: Variant = (vs["gather_state"] as Dictionary)[gk]
				if not (gr is Dictionary):
					return "TRVL.gather_state[%s] must be a Dictionary" % str(gk)
				if (gr as Dictionary).has("items") and not ((gr as Dictionary)["items"] is Dictionary):
					return "TRVL.gather_state[%s].items must be a Dictionary" % str(gk)
		if vs.has("preset_name") and not (vs["preset_name"] is String):
			return "TRVL.preset_name must be a String"
		if vs.has("home_land") and not (vs["home_land"] is String):
			return "TRVL.home_land must be a String"
		if vs.has("own_rules") and not (vs["own_rules"] is Dictionary):
			return "TRVL.own_rules must be a Dictionary"
		if vs.has("pack_peoples") and CultureRegistry.fault(vs["pack_peoples"]) != "":
			return "TRVL.pack_peoples " + CultureRegistry.fault(vs["pack_peoples"])
		if vs.has("kept_places") and not (vs["kept_places"] is Array):
			return "TRVL.kept_places must be an Array"
		if vs.has("pack_preset") and not (vs["pack_preset"] is Dictionary):
			return "TRVL.pack_preset must be a Dictionary"
		if vs.has("journey") and not (vs["journey"] is Dictionary):
			return "TRVL.journey must be a Dictionary"
		for nk: String in ["world_seed", "home_land_seed", "home_land_rev", "country_rev", "ground_rev", "country_shape", "plants_rev", "jump_in_year", "active_settlement_id"]:
			if vs.has(nk) and not ValleySession._is_num(vs[nk]):
				return "TRVL.%s must be numeric" % nk
		var st: Variant = vs.get("structure_states", {})
		if not ValleySession._is_int_keyed(st):
			return "TRVL.structure_states must be an int-keyed Dictionary"
		for k in (st as Dictionary):
			var row: Variant = (st as Dictionary)[k]
			if not (row is Dictionary):
				return "TRVL.structure_states[%s] must be a Dictionary" % str(k)
			for bk: String in ValleySession._STRUCT_BOOL_KEYS:
				if (row as Dictionary).has(bk) and not ((row as Dictionary)[bk] is bool):
					return "TRVL.structure_states[%s].%s must be a bool" % [str(k), bk]
			for ik: String in ValleySession._STRUCT_INT_KEYS:
				if (row as Dictionary).has(ik) and not ValleySession._is_num((row as Dictionary)[ik]):
					return "TRVL.structure_states[%s].%s must be numeric" % [str(k), ik]
		var dh: Variant = vs.get("deed_history", [])
		if not (dh is Array):
			return "TRVL.deed_history must be an Array"
		for item in (dh as Array):
			if not (item is Dictionary):
				return "TRVL.deed_history entry must be a Dictionary"
		var vh: Variant = vs.get("voxel_hashes", {})
		if not ValleySession._is_int_keyed(vh):
			return "TRVL.voxel_hashes must be an int-keyed Dictionary"
		for k in (vh as Dictionary):
			if not ((vh as Dictionary)[k] is String):
				return "TRVL.voxel_hashes[%s] must be a String" % str(k)
		if not (vs.get("voxel_summary", {}) is Dictionary):
			return "TRVL.voxel_summary must be a Dictionary"
		var vm: Variant = vs.get("valley_map", {})
		if not (vm is Dictionary):
			return "TRVL.valley_map must be a Dictionary"
		var hs: Variant = (vm as Dictionary).get("hamlets", [])
		if not (hs is Array):
			return "TRVL.valley_map.hamlets must be an Array"
		for h_item in (hs as Array):
			if not (h_item is Dictionary) or not ValleySession._is_num((h_item as Dictionary).get("settlement_id", 0)):
				return "TRVL.valley_map.hamlets entry malformed"
		var br: Variant = (vm as Dictionary).get("baseline_ruined", {})
		if not ValleySession._is_int_keyed(br):
			return "TRVL.valley_map.baseline_ruined must be an int-keyed Dictionary"
		for k in (br as Dictionary):
			if not ValleySession._is_num((br as Dictionary)[k]):
				return "TRVL.valley_map.baseline_ruined[%s] must be numeric" % str(k)
		return ""


class _EconSaveAdapter extends RefCounted:
	const SCHEMA_VERSION := 1
	var _session: ValleySession
	var restored_slot_meta: Dictionary = {}   # slot: int -> {person_id, joined, focus_province, last_client_seq, flags}

	func _init(session: ValleySession) -> void:
		_session = session

	func save_chunk_tag() -> String:
		return "ECON"

	func save_chunk_scope() -> String:
		return "mixed"

	func begin_staged_load() -> void:
		restored_slot_meta.clear()

	func clear_staged_load() -> void:
		restored_slot_meta.clear()

	func save_shared_dict() -> Dictionary:
		var full := _session.surfaces.to_dict()
		full.erase("players")
		full["schema_version"] = SCHEMA_VERSION
		return full

	func to_dict(slot: int) -> Dictionary:
		if not _session.surfaces.has_player(slot):
			return {"schema_version": SCHEMA_VERSION, "present": false}
		var sd := _session.surfaces.slot_to_dict(slot)
		sd["schema_version"] = SCHEMA_VERSION
		sd["present"] = true
		return sd

	func load_shared_dict(raw: Variant) -> Dictionary:
		var err := _validate_shared(raw)
		if err != "":
			return {"ok": false, "error": err}
		var d: Dictionary = raw
		var s: ValleySurfaces = _session.surfaces
		s.seed = int(d.get("seed", 1))
		s.world_hour = int(d.get("world_hour", 8))
		s.tick = int(d.get("tick", 0))
		s._next_fine_id = int(d.get("next_fine_id", 1))
		s._next_comp_id = int(d.get("next_comp_id", 1))
		if d.has("needs_mode"):
			s.needs.call(&"set_mode", StringName(String(d["needs_mode"])))
		var md: Dictionary = d.get("market", {})
		s.market.settlement_id = StringName(String(md.get("settlement_id", "hub_meadow")))
		s.market.merchant_coin = int(md.get("merchant_coin", 2000))
		s.market.stock = {}
		var raw_stock: Dictionary = md.get("stock", {})
		for gk in raw_stock:
			s.market.stock[StringName(String(gk))] = int(raw_stock[gk])
		s.market.price_mult_bp = {}
		var raw_mult: Dictionary = md.get("price_mult_bp", {})
		for mk in raw_mult:
			s.market.price_mult_bp[StringName(String(mk))] = int(raw_mult[mk])
		s.load_places(d)      # lane N: the outlying markets' purses and stocks, written since cloud F and never read back
		var pc: Dictionary = d.get("pending_compression", {})
		var sleepers := {}
		for sk in pc.get("sleepers", {}):
			sleepers[String(sk).to_int()] = StringName(String((pc["sleepers"] as Dictionary)[sk]))
		var votes := {}
		for vk in pc.get("votes", {}):
			votes[String(vk).to_int()] = bool((pc["votes"] as Dictionary)[vk])
		s.pending_compression = {
			active = bool(pc.get("active", false)),
			id = int(pc.get("id", 0)),
			kind = StringName(String(pc.get("kind", ""))),
			hours = int(pc.get("hours", 0)),
			sleepers = sleepers,
			votes = votes,
		}
		s.deeds_log.clear()
		for dd in d.get("deeds_log", []):
			var ddd: Dictionary = dd
			s.deeds_log.append({
				tick = int(ddd.get("tick", 0)),
				hour = int(ddd.get("hour", 0)),
				kind = StringName(String(ddd.get("kind", ""))),
				player_slot = int(ddd.get("player_slot", 0)),
				person_id = int(ddd.get("person_id", 0)),
				payload = (ddd.get("payload", {}) as Dictionary).duplicate(true),
			})
		s._players.clear()
		restored_slot_meta.clear()
		return {"ok": true, "error": ""}

	func from_dict(slot: int, raw: Variant) -> Dictionary:
		if slot < 0 or slot >= SaveGame.SHARED_SECTION:
			return {"ok": false, "error": "ECON invalid slot %d" % slot}
		var err := _validate_slot(slot, raw)
		if err != "":
			return {"ok": false, "error": err}
		var pd: Dictionary = raw
		if pd.has("present") and not bool(pd["present"]):
			return {"ok": true, "error": ""}
		# Restore player state WITHOUT mutating live game_session.slots (commit applies slot_meta after load succeeds!).
		var s: ValleySurfaces = _session.surfaces
		var prev_slots := s.slots
		var scratch_slots := PlayerSlots.new()
		s.slots = scratch_slots
		s.restore_slot_from_dict(slot, pd)
		s.slots = prev_slots

		var sm: Dictionary = pd.get("slot_meta", {})
		restored_slot_meta[slot] = {
			"person_id": int(pd.get("person_id", 0)),
			"joined": int(sm.get("joined", 0)),
			"focus_province": int(sm.get("focus_province", 0)),
			"last_client_seq": int(sm.get("last_client_seq", 0)),
			"flags": int(sm.get("flags", PlayerSlots.ACTIVE)),
		}
		return {"ok": true, "error": ""}

	static func _validate_shared(raw: Variant) -> String:
		if not (raw is Dictionary):
			return "ECON shared section must be a Dictionary"
		var d: Dictionary = raw
		if not d.has("schema_version") or not ValleySession._is_num(d["schema_version"]) or int(d["schema_version"]) != SCHEMA_VERSION:
			return "ECON unsupported schema_version"
		for nk: String in ["seed", "world_hour", "tick", "next_fine_id", "next_comp_id"]:
			if not d.has(nk) or not ValleySession._is_num(d[nk]):
				return "ECON.%s must be numeric" % nk
		if d.has("needs_mode"):
			if not (d["needs_mode"] is String):
				return "ECON.needs_mode must be a String"
			var nm := String(d["needs_mode"])
			if nm != String(ValleySurfaces.NEEDS_MODE_OFF) and nm != String(ValleySurfaces.NEEDS_MODE_WET_COLD):
				return "ECON.needs_mode invalid value '%s'" % nm
		var md_v: Variant = d.get("market", null)
		if not (md_v is Dictionary):
			return "ECON.market must be a Dictionary"
		var md: Dictionary = md_v
		if not (md.get("settlement_id", "") is String) or not ValleySession._is_num(md.get("merchant_coin", 0)):
			return "ECON.market malformed"
		for mdict_k: String in ["stock", "price_mult_bp"]:
			var sub_v: Variant = md.get(mdict_k, null)
			if not (sub_v is Dictionary):
				return "ECON.market.%s must be a Dictionary" % mdict_k
			for k in (sub_v as Dictionary):
				if not ValleySession._is_num((sub_v as Dictionary)[k]):
					return "ECON.market.%s[%s] must be numeric" % [mdict_k, str(k)]
		var pc_v: Variant = d.get("pending_compression", null)
		if not (pc_v is Dictionary):
			return "ECON.pending_compression must be a Dictionary"
		var pc: Dictionary = pc_v
		if not (pc.get("active", false) is bool) or not ValleySession._is_num(pc.get("id", 0)) or not ValleySession._is_num(pc.get("hours", 0)):
			return "ECON.pending_compression malformed"
		if not ValleySession._is_int_keyed(pc.get("sleepers", {})) or not ValleySession._is_int_keyed(pc.get("votes", {})):
			return "ECON.pending_compression sleepers/votes malformed"
		var dl_v: Variant = d.get("deeds_log", [])
		if not (dl_v is Array):
			return "ECON.deeds_log must be an Array"
		for dd in (dl_v as Array):
			if not (dd is Dictionary):
				return "ECON.deeds_log entry must be a Dictionary"
		return ""

	static func _validate_slot(slot: int, raw: Variant) -> String:
		if not (raw is Dictionary):
			return "ECON slot %d must be a Dictionary" % slot
		var pd: Dictionary = raw
		if not pd.has("schema_version") or not ValleySession._is_num(pd["schema_version"]) or int(pd["schema_version"]) != SCHEMA_VERSION:
			return "ECON slot %d unsupported schema_version" % slot
		if pd.has("present") and not (pd["present"] is bool):
			return "ECON slot %d present must be a bool" % slot
		if pd.has("present") and not bool(pd["present"]):
			return ""
		for nk: String in ["person_id", "coin", "hp", "max_hp", "bounty", "shifts_worked", "rest_count"]:
			if not pd.has(nk) or not ValleySession._is_num(pd[nk]):
				return "ECON slot %d.%s must be numeric" % [slot, nk]
		if pd.has("wanted") and not (pd["wanted"] is bool):
			return "ECON slot %d.wanted must be a bool" % slot
		for dk: String in ["inventory", "leases"]:
			var dv: Variant = pd.get(dk, null)
			if not (dv is Dictionary):
				return "ECON slot %d.%s must be a Dictionary" % [slot, dk]
			for k in (dv as Dictionary):
				if not ValleySession._is_num((dv as Dictionary)[k]):
					return "ECON slot %d.%s[%s] must be numeric" % [slot, dk, str(k)]
		var rr: Variant = pd.get("rented_room", null)
		if not (rr is Dictionary) or not ((rr as Dictionary).get("active", false) is bool) or not ValleySession._is_num((rr as Dictionary).get("nights_left", 0)):
			return "ECON slot %d.rented_room malformed" % slot
		var fines: Variant = pd.get("fines", [])
		if not (fines is Array):
			return "ECON slot %d.fines must be an Array" % slot
		for fv in (fines as Array):
			if not (fv is Dictionary) or not ValleySession._is_num((fv as Dictionary).get("id", 0)) or not ValleySession._is_num((fv as Dictionary).get("amount", 0)):
				return "ECON slot %d.fines entry malformed" % slot
		var disc: Variant = pd.get("map_discovered", [])
		if not (disc is Array):
			return "ECON slot %d.map_discovered must be an Array" % slot
		for dv in (disc as Array):
			if not (dv is Array) or (dv as Array).size() < 3 or not ValleySession._is_num((dv as Array)[0]) or not ValleySession._is_num((dv as Array)[1]):
				return "ECON slot %d.map_discovered entry malformed" % slot
		var pins: Variant = pd.get("map_pins", [])
		if not (pins is Array):
			return "ECON slot %d.map_pins must be an Array" % slot
		for pv in (pins as Array):
			if not (pv is Dictionary):
				return "ECON slot %d.map_pins entry must be a Dictionary" % slot
			var ppos: Variant = (pv as Dictionary).get("pos", null)
			if not (ppos is Array) or (ppos as Array).size() < 2 or not ValleySession._is_num((ppos as Array)[0]) or not ValleySession._is_num((ppos as Array)[1]):
				return "ECON slot %d.map_pins.pos malformed" % slot
		var journal: Variant = pd.get("journal", [])
		if not (journal is Array):
			return "ECON slot %d.journal must be an Array" % slot
		for jv in (journal as Array):
			if not (jv is Dictionary):
				return "ECON slot %d.journal entry must be a Dictionary" % slot
		var sm: Variant = pd.get("slot_meta", {})
		if not (sm is Dictionary):
			return "ECON slot %d.slot_meta must be a Dictionary" % slot
		var nd: Variant = pd.get("needs", {})
		if not (nd is Dictionary):
			return "ECON slot %d.needs must be a Dictionary" % slot
		for fnk: String in ["wetness", "cold", "body_temp_c", "stamina_regen_mult"]:
			if (nd as Dictionary).has(fnk) and not ValleySession._is_num((nd as Dictionary)[fnk]):
				return "ECON slot %d.needs.%s must be finite numeric" % [slot, fnk]
		return ""
