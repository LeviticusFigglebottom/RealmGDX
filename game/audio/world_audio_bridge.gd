class_name WorldAudioBridge
extends Node
## Reusable live gameplay-to-SoundBank audio signal router for RealmGDX
## (JOB-034, GAPS G-26 & G-33).
##
## Connects live gameplay systems (`RigActor`, `MagicSystem`, `SwimController`,
## `MatterWatch`, `MaterialAudio`, `ClientPrefsStore`, and per-slot caption bars /
## `CaptionStrip` overlays) cleanly to `SoundBank` (`res://audio/sound_bank.gd`)
## with ZERO invasive edits to combat, magic, swimming, or matter modules.
##
## Architecture & Safety:
##   - ZERO player singletons (strictly MULTIPLAYER_READY: all routing is keyed by
##     explicit `RigActor` instance / `player_slot`, never a global player lookup).
##   - ZERO raw engine RNG calls (uses canonical `RealmRng` exclusively).
##   - Idempotent `attach_*` / `detach_*` with full cleanup in `detach_all()` and
##     `_exit_tree()` -> 0 signal leaks, 0 orphan nodes, clean AudioServer bus state.

signal bridge_event(receipt: Dictionary)
signal submerge_changed(slot: int, submerged: bool)

const FIRE_SPREAD_INTERVAL_S := 2.4
const SUBMERGE_CUTOFF_HZ := 550.0
const SUBMERGE_RESONANCE := 0.45
const MAX_BRIDGE_LOG := 256
## What a body does to itself: RigActor.noise -> the row of deeds.json.
const BODY_DEEDS := {&"yield": "body.kneels", &"sits": "body.sits", &"rises": "body.rises", &"bench_takes": "seat.takes", &"bench_lets_go": "seat.lets_go"}

## Canonical weapon family -> Batch-1 swing cue (mirrors data/audio/sound_requests.json).
const WEAPON_SWING_CUES := {
	"blade": &"wpn_swing_blade",
	"short": &"wpn_swing_short",
	"heavy": &"wpn_swing_heavy",
	"blunt": &"wpn_swing_blunt",
	"polearm": &"wpn_swing_polearm",
	"ranged": &"wpn_ranged_release",
	"thrown": &"wpn_thrown_release",
	"unarmed": &"wpn_swing_unarmed",
	"fist": &"wpn_swing_unarmed",
	"": &"wpn_swing_unarmed",
}

## Armour material / alias -> Batch-1 impact cue (mirrors data/combat/gear_materials.json).
const ARMOUR_HIT_CUES := {
	"flesh": &"hit_flesh",
	"": &"hit_flesh",
	"gear.fiber": &"thud_cloth",
	"gear.fur": &"thud_cloth",
	"cloth": &"thud_cloth",
	"fiber": &"thud_cloth",
	"fur": &"thud_cloth",
	"linen": &"thud_cloth",
	"wool": &"thud_cloth",
	"gear.hide": &"hit_leather",
	"gear.hardened_hide": &"hit_leather",
	"leather": &"hit_leather",
	"hide": &"hit_leather",
	"gear.ferrous": &"hit_plate",
	"gear.ferrous_fine": &"hit_plate",
	"gear.alloy_soft": &"hit_plate",
	"gear.noble": &"hit_plate",
	"plate": &"hit_plate",
	"metal": &"hit_plate",
	"mail": &"hit_plate",
	"iron": &"hit_plate",
	"steel": &"hit_plate",
	"gear.bone": &"hit_bone_chitin",
	"gear.chitin": &"hit_bone_chitin",
	"bone": &"hit_bone_chitin",
	"chitin": &"hit_bone_chitin",
	"shell": &"hit_bone_chitin",
	"gear.timber": &"impact_wood",
	"timber": &"impact_wood",
	"wood": &"impact_wood",
}

## Spell school / theme name / alias -> canonical MatterSim substance id.
const SPELL_SCHOOL_ALIASES := {
	"heat": "heat",
	"fire": "heat",
	"flame": "heat",
	"pyre": "heat",
	"school.heat": "heat",
	"cold": "cold",
	"frost": "cold",
	"ice": "cold",
	"rime": "cold",
	"school.cold": "cold",
	"charge": "charge",
	"storm": "charge",
	"lightning": "charge",
	"shock": "charge",
	"tempest": "charge",
	"electric": "charge",
	"school.charge": "charge",
	"water": "water",
	"tide": "water",
	"aqua": "water",
	"flood": "water",
	"school.water": "water",
	"earth": "earth",
	"stone": "earth",
	"earthcraft": "earth",
	"terra": "earth",
	"school.earth": "earth",
	"air": "air",
	"wind": "air",
	"gale": "air",
	"galecraft": "air",
	"school.air": "air",
	"rot": "rot",
	"shadow": "rot",
	"decay": "rot",
	"acid": "rot",
	"blight": "rot",
	"profane": "rot",
	"necromancy": "rot",
	"school.rot": "rot",
	"sanctity": "sanctity",
	"ward": "sanctity",
	"heal": "sanctity",
	"holy": "sanctity",
	"litany": "sanctity",
	"light": "sanctity",
	"blessing": "sanctity",
	"school.sanctity": "sanctity",
	"mind": "mind",
	"glamour": "mind",
	"charm": "mind",
	"illusion": "mind",
	"fear": "mind",
	"school.mind": "mind",
}

## Actor body plan / family alias -> [hurt_cue, death_cue].
const BODY_VOICE_CUES := {
	"humanoid": [&"actor_humanoid_hurt", &"actor_humanoid_death"],
	"biped_barony": [&"actor_humanoid_hurt", &"actor_humanoid_death"],
	"skeleton": [&"actor_skeleton_hurt", &"actor_skeleton_death"],
	"beast": [&"actor_beast_hurt", &"actor_beast_death"],
	"quadruped_canid": [&"actor_beast_hurt", &"actor_beast_death"],
	"quadruped_feline": [&"actor_beast_hurt", &"actor_beast_death"],
	"quadruped_heavy": [&"actor_beast_hurt", &"actor_beast_death"],
	"biped_giant": [&"actor_beast_hurt", &"actor_beast_death"],
	"reptile": [&"actor_reptile_hurt", &"actor_reptile_death"],
	"reptile_low": [&"actor_reptile_hurt", &"actor_reptile_death"],
	"serpentine": [&"actor_reptile_hurt", &"actor_reptile_death"],
	"dragon_winged": [&"actor_reptile_hurt", &"actor_reptile_death"],
	"wyrm": [&"actor_reptile_hurt", &"actor_reptile_death"],
	"insect": [&"actor_insect_hurt", &"actor_insect_death"],
	"insectoid_8": [&"actor_insect_hurt", &"actor_insect_death"],
	"insectoid_6_swarm": [&"actor_insect_hurt", &"actor_insect_death"],
	"swarm_cloud": [&"actor_insect_hurt", &"actor_insect_death"],
	"spirit": [&"actor_spirit_hurt", &"actor_spirit_death"],
	"ghost": [&"actor_spirit_hurt", &"actor_spirit_death"],
	"wraith": [&"actor_spirit_hurt", &"actor_spirit_death"],
	"avian": [&"actor_avian_hurt", &"actor_avian_death"],
	"avian_large": [&"actor_avian_hurt", &"actor_avian_death"],
	"ooze": [&"actor_ooze_hurt", &"actor_ooze_death"],
	"amorphous": [&"actor_ooze_hurt", &"actor_ooze_death"],
	"aquatic": [&"actor_ooze_hurt", &"actor_ooze_death"],
	"construct": [&"actor_construct_hurt", &"actor_construct_death"],
	"plant_mass": [&"actor_construct_hurt", &"actor_construct_death"],
	"golem": [&"actor_construct_hurt", &"actor_construct_death"],
}

## Fire / MatterSim event kind -> canonical Batch-1 reaction cue.
const FIRE_EVENT_CUES := {
	&"ignite": &"matter_ignite",
	&"ignition": &"matter_ignite",
	&"fire_started": &"matter_ignite",
	&"spread": &"matter_fire_spread",
	&"fire_spread": &"matter_fire_spread",
	&"crackle": &"matter_fire_spread",
	&"burn": &"matter_fire_spread",
	&"douse": &"matter_quench_steam",
	&"quench": &"matter_quench_steam",
	&"quench_steam": &"matter_quench_steam",
	&"steam": &"matter_quench_steam",
	&"fire_out": &"matter_quench_steam",
	&"extinguish": &"matter_quench_steam",
	&"freeze": &"matter_freeze",
	&"frost": &"matter_freeze",
	&"arc": &"matter_electric_arc",
	&"electric_arc": &"matter_electric_arc",
	&"shock": &"matter_electric_arc",
	&"corrode": &"matter_corrode",
	&"corrosion": &"matter_corrode",
	&"acid": &"matter_corrode",
	&"ward": &"matter_sanctity_ward",
	&"sanctity_ward": &"matter_sanctity_ward",
	&"hallow": &"matter_sanctity_ward",
}

## UI foley action / alias -> canonical on-disk UI cue (mirrors game/audio/sounds.json).
const UI_FOLEY_CUES := {
	&"click": &"ui_click",
	&"hover_click": &"ui_click",
	&"ui_click": &"ui_click",
	&"panel_open": &"ui_panel_open",
	&"ui_panel_open": &"ui_panel_open",
	&"panel_close": &"ui_panel_close",
	&"ui_panel_close": &"ui_panel_close",
	&"coin": &"ui_coin_clink",
	&"coin_clink": &"ui_coin_clink",
	&"ui_coin_clink": &"ui_coin_clink",
	&"notice": &"ui_notice_chime",
	&"toast_notice": &"ui_notice_chime",
	&"ui_notice_chime": &"ui_notice_chime",
	&"level_unlock": &"ui_level_unlock",
	&"ui_level_unlock": &"ui_level_unlock",
	&"task_begun": &"task_begun",         # the journal's card (ui/hud/task_card.gd): begun, moved on, done, lost
	&"task_moved": &"task_moved",
	&"task_done": &"task_done",
	&"task_lost": &"task_lost",
	&"aim_done": &"aim_done",             # the goal line, when no card says it (audio/aim_sound.gd)
	&"aim_changed": &"aim_changed",
	&"button_click": &"ui_click",
	&"ui_refuse": &"ui_click",
	&"parchment": &"page_turn",
	&"parchment_turn": &"page_turn",
	&"page_turn": &"page_turn",
}

## Common biome aliases (supplements dynamic data/biomes/_index.json family lookup).
const BIOME_FAMILY_ALIASES := {
	"meadow": "temperate",
	"forest": "temperate",
	"woods": "temperate",
	"woodland": "temperate",
	"vale": "temperate",
	"hills": "temperate",
	"moor": "highland",
	"mountain": "highland",
	"upland": "highland",
	"marsh": "wetland",
	"swamp": "wetland",
	"bog": "wetland",
	"lake": "wetland",
	"river": "wetland",
	"coast": "coastal",
	"ocean": "coastal",
	"sea": "coastal",
	"shore": "coastal",
	"snow": "cold",
	"arctic": "cold",
	"ice": "cold",
	"canyon": "arid",
	"dry": "arid",
	"desert": "hot",
	"dunes": "hot",
	"volcano": "volcanic",
	"lava": "volcanic",
	"ash": "volcanic",
	"crystal": "arcane",
	"fungal": "arcane",
	"rainforest": "tropical",
	"barrow": "dark",
	"blight": "dark",
	"cave": "subterranean",
	"cavern": "subterranean",
	"dungeon": "subterranean",
	"crypt": "subterranean",
}

static var _biome_family_cache: Dictionary = {}
static var _biome_index_loaded: bool = false
static var _biome_index_country: bool = false     # read while the country was on: it has lands of its own

var sound_bank: SoundBank = null
var auto_tick: bool = true
var bridge_seed: int = 0
## cloud AU: PeopleVoice while it is mounted (game/audio/world/people_voice.gd). It is asked first for a step or a blow;
## without it, or when it has no answer, the cue plays as it always did.
var people: Node = null
## CombatFeelHooks: the blow whose layers it is about to play ({material, family, heavy, kind, foe, on_hero}); {} = none.
var blow: Dictionary = {}

var _owns_sound_bank: bool = false
var _deeds: Dictionary = {}                     # data/audio/deeds.json: when -> [cue, dB, metres]
var _prefs: ClientPrefsStore = null
var _active_slot: int = 0
var _slot_event_seq: Dictionary = {}            # slot (int) -> isolated per-slot counter
var _pitch_hashes: Dictionary = {}              # tag/cue -> RealmRng.hash_string(tag)
var _mount_hashes: Dictionary = {}              # cue: StringName -> RealmRng.hash_string("mount:" + String(cue))
var _sim_clock: float = 0.0
var _event_log: Array[Dictionary] = []
var _event_log_head: int = 0

# Attached system registries (idempotent, keyed for clean detachment)
var _actors: Dictionary = {}                    # actor_iid (int) -> Dictionary
var _actor_by_id: Dictionary = {}               # actor_id (int) -> actor_iid (int)
var _magic_records: Array[Dictionary] = []      # [{magic, cb_release, cb_impact, cb_backlash, cb_tell}]
var _swim_records: Array[Dictionary] = []       # [{swim, cb_enter, cb_exit, cb_breath, cb_drown}]
var _swim_actors: Dictionary = {}               # swim_iid (int) -> Array[RigActor]
var _swim_stroke_n: Dictionary = {}             # actor_iid (int) -> hands heard so far (RigActor.stroke_n)
var _swim_head_under: Dictionary = {}           # slot_key (int) -> bool
var _submerged_slots: Dictionary = {}           # slot_key (int) -> bool
var _matter_records: Array[Dictionary] = []     # [{watch, cb_fire_started, cb_fire_out, cb_damaged, cb_opened}]
var _active_fires: Dictionary = {}              # fire_key (String) -> {pos, acc, slot}
var _material_audios: Array[MaterialAudio] = []
var _caption_callbacks: Dictionary = {}         # slot (int) -> Array[Callable]
var _caption_strips: Array[CaptionStrip] = []
var _caption_signal_connected: bool = false
var _current_biome_id: String = ""
var _places_sound := false                 # give_way_to_places()

# Underwater low-pass filter handles added to AudioServer (removed cleanly on surface / detach_all)
var _submerge_fx: Dictionary = {}               # bus_name (StringName) -> AudioEffectLowPassFilter


func _ready() -> void:
	name = "WorldAudioBridge" if name == "" else name
	_ensure_sound_bank()


func _exit_tree() -> void:
	detach_all()


func _physics_process(delta: float) -> void:
	if auto_tick:
		tick(delta)


## Under this he has not landed, he was set down (RigActor.landing_impact, a tenth of the fall in m/s: under 1.2 m/s his knees do
## not give either). A scene lets him go a few centimetres over its floor, and that was the loudest sound of the whole inn.
const SET_DOWN := 0.12

## Explicit idempotent initialization (works both inside and outside SceneTree).
func setup(
	bank: SoundBank = null,
	prefs_store: ClientPrefsStore = null,
	listener_slot: int = 0,
	p_seed: int = 0
) -> SoundBank:
	bridge_seed = p_seed
	var deeds: Variant = DataRoot.load_json("audio/deeds.json")
	_deeds = deeds if deeds is Dictionary else {}
	_active_slot = maxi(0, listener_slot)
	if bank != null:
		set_sound_bank(bank)
	else:
		_ensure_sound_bank()
	if sound_bank.variants_of(&"shove_hands").is_empty():      # a scene that has not taken the deeds in (the living valley has, and warms all)
		sound_bank.add_manifest("res://audio/deed_sounds.json")
		sound_bank.warm("deed_sounds.json")
	if prefs_store != null:
		sync_prefs(prefs_store, _active_slot)
	return sound_bank


## Binds an external SoundBank (does not take ownership of its lifetime).
func set_sound_bank(bank: SoundBank) -> void:
	if bank == sound_bank:
		return
	if _caption_signal_connected and is_instance_valid(sound_bank):
		if sound_bank.caption_emitted.is_connected(_on_sound_bank_caption_emitted):
			sound_bank.caption_emitted.disconnect(_on_sound_bank_caption_emitted)
	_caption_signal_connected = false

	# Re-bridge attached MaterialAudios onto the new bank cleanly
	var prev_mas := _material_audios.duplicate()
	if is_instance_valid(sound_bank):
		for ma: MaterialAudio in prev_mas:
			sound_bank.unbridge_material_audio(ma)

	if _owns_sound_bank and is_instance_valid(sound_bank):
		if sound_bank.get_parent() == self:
			remove_child(sound_bank)
		sound_bank.free()
		_owns_sound_bank = false

	sound_bank = bank
	if sound_bank != null:
		if sound_bank.entry_count() == 0:
			sound_bank.setup(SoundBank.DEFAULT_SOUNDS_JSON, SoundBank.DEFAULT_REQUESTS_REL, _prefs, _active_slot)
		for ma: MaterialAudio in prev_mas:
			sound_bank.bridge_material_audio(ma)
		if not _caption_callbacks.is_empty():
			_ensure_caption_connection()


func _ensure_sound_bank() -> SoundBank:
	if is_instance_valid(sound_bank):
		if sound_bank.entry_count() == 0:
			sound_bank.setup(SoundBank.DEFAULT_SOUNDS_JSON, SoundBank.DEFAULT_REQUESTS_REL, _prefs, _active_slot)
		return sound_bank
	sound_bank = SoundBank.new()
	sound_bank.name = "SoundBank"
	_owns_sound_bank = true
	add_child(sound_bank)
	sound_bank.setup(SoundBank.DEFAULT_SOUNDS_JSON, SoundBank.DEFAULT_REQUESTS_REL, _prefs, _active_slot)
	return sound_bank


func _next_pitch(tag: String, slot: int, base_pitch: float = 1.0, jitter: float = 0.04) -> float:
	var n: int = int(_slot_event_seq.get(slot, 0)) + 1
	_slot_event_seq[slot] = n
	var h: int
	if _pitch_hashes.has(tag):
		h = int(_pitch_hashes[tag])
	else:
		h = RealmRng.hash_string(tag)
		_pitch_hashes[tag] = h
	var u := RealmRng.draw_f01(bridge_seed, slot, RealmRng.STREAM_CNT_TEXT, h, n)
	var p := base_pitch + (u * 2.0 - 1.0) * jitter
	return clampf(p, 0.4, 2.5)


func _next_mount_pitch(cue: StringName, slot: int, base_pitch: float, jitter: float) -> float:
	var n: int = int(_slot_event_seq.get(slot, 0)) + 1
	_slot_event_seq[slot] = n
	var h: int
	if _mount_hashes.has(cue):
		h = int(_mount_hashes[cue])
	else:
		h = RealmRng.hash_string("mount:" + String(cue))
		_mount_hashes[cue] = h
	var u := RealmRng.draw_f01(bridge_seed, slot, RealmRng.STREAM_CNT_TEXT, h, n)
	return clampf(base_pitch + (u * 2.0 - 1.0) * jitter, 0.4, 2.5)


func _play_people(cue: StringName, pos: Vector3, slot: int, pitch: float, vol_db: float, ctx: Dictionary) -> Dictionary:
	if people != null and is_instance_valid(people):
		var got: Dictionary = people.call(&"answer", cue, pos, slot, pitch, vol_db, ctx)
		if not got.is_empty():
			return got
	return _ensure_sound_bank().play_3d(cue, pos, SoundBank.BUS_SFX, bridge_seed, slot, pitch, vol_db)


func _push_event_log(rec: Dictionary) -> void:
	if _event_log.size() < MAX_BRIDGE_LOG:
		_event_log.append(rec)
	else:
		_event_log[_event_log_head] = rec
		_event_log_head = (_event_log_head + 1) % MAX_BRIDGE_LOG


func _record_bridge_event(category: StringName, receipt: Dictionary, extra: Dictionary = {}) -> Dictionary:
	var rec := receipt.duplicate(false)
	rec["category"] = category
	for k: Variant in extra.keys():
		rec[k] = extra[k]
	_push_event_log(rec)
	bridge_event.emit(rec)
	return rec


func _slot_for_actor(actor: RigActor) -> int:
	if is_instance_valid(actor) and actor.slot >= 0:
		return actor.slot
	return _active_slot


func _slot_for_actor_id(actor_id: int) -> int:
	if _actor_by_id.has(actor_id):
		var iid := int(_actor_by_id[actor_id])
		if _actors.has(iid):
			var rec: Dictionary = _actors[iid]
			var a: RigActor = rec.get("actor", null)
			if is_instance_valid(a) and a.slot >= 0:
				return a.slot
	return _active_slot


# ==============================================================================
# 1. RigActor Combat, Movement & Vitals Bridge
# ==============================================================================

## Connects a live RigActor (weapon swings, hits by armour material, blocks, parries,
## guard breaks, hurt/downed/death by body type, jump/land/footsteps) to SoundBank.
func attach_actor(
	actor: RigActor,
	body_type: String = "humanoid",
	armour_material: String = "flesh",
	surface_provider: Callable = Callable()
) -> bool:
	if not is_instance_valid(actor):
		return false
	_ensure_sound_bank()
	var iid := actor.get_instance_id()
	if _actors.has(iid):
		var existing: Dictionary = _actors[iid]
		existing["body_type"] = _norm_token(body_type, "humanoid")
		existing["armour_material"] = _norm_token(armour_material, "flesh")
		if surface_provider.is_valid():
			existing["surface_provider"] = surface_provider
		return true

	var cb_noise := _on_actor_noise.bind(iid)
	var cb_hit_dealt := _on_actor_hit_dealt.bind(iid)
	var cb_downed := _on_actor_downed.bind(iid)
	var cb_died := _on_actor_died.bind(iid)
	var cb_fsm_state := _on_actor_fsm_state_changed.bind(iid)

	if not actor.anim_event.is_connected(_on_actor_beat):
		actor.anim_event.connect(_on_actor_beat)
	actor.noise.connect(cb_noise)
	actor.hit_dealt.connect(cb_hit_dealt)
	actor.downed.connect(cb_downed)
	actor.died.connect(cb_died)
	if actor.fsm != null:
		actor.fsm.state_changed.connect(cb_fsm_state)

	var init_hc := 0
	if actor.anim != null:
		init_hc = int(floor(actor.anim.phase / PI))

	_actors[iid] = {
		"actor": actor,
		"actor_id": actor.actor_id,
		"fsm": actor.fsm,
		"body_type": _norm_token(body_type, "humanoid"),
		"armour_material": _norm_token(armour_material, "flesh"),
		"shield_material": "",
		"surface_provider": surface_provider,
		"default_surface": VoxelPalette.Surface.STONE,
		"last_half_cycle": init_hc,
		"last_swing_id": -1,
		"last_down_clock": -999.0,
		"stroke_n": actor.stroke_n,
		"cb_noise": cb_noise,
		"cb_hit_dealt": cb_hit_dealt,
		"cb_downed": cb_downed,
		"cb_died": cb_died,
		"cb_fsm_state": cb_fsm_state,
	}
	if actor.actor_id != 0:
		_actor_by_id[actor.actor_id] = iid
	return true


func detach_actor(actor: RigActor) -> void:
	if actor == null:
		return
	_detach_actor_by_iid(actor.get_instance_id())


func _detach_actor_by_iid(iid: int) -> void:
	if not _actors.has(iid):
		return
	var rec: Dictionary = _actors[iid]
	var actor_obj: Variant = rec.get("actor", null)
	var fsm_obj: Variant = rec.get("fsm", null)
	if is_instance_valid(actor_obj):
		var a := actor_obj as RigActor
		var cb_noise: Callable = rec["cb_noise"]
		var cb_hit_dealt: Callable = rec["cb_hit_dealt"]
		var cb_downed: Callable = rec["cb_downed"]
		var cb_died: Callable = rec["cb_died"]
		if a.anim_event.is_connected(_on_actor_beat):
			a.anim_event.disconnect(_on_actor_beat)
		if a.noise.is_connected(cb_noise):
			a.noise.disconnect(cb_noise)
		if a.hit_dealt.is_connected(cb_hit_dealt):
			a.hit_dealt.disconnect(cb_hit_dealt)
		if a.downed.is_connected(cb_downed):
			a.downed.disconnect(cb_downed)
		if a.died.is_connected(cb_died):
			a.died.disconnect(cb_died)
	if fsm_obj is ActionFSM:
		var f := fsm_obj as ActionFSM
		var cb_fsm: Callable = rec["cb_fsm_state"]
		if f.state_changed.is_connected(cb_fsm):
			f.state_changed.disconnect(cb_fsm)
	var aid := int(rec.get("actor_id", 0))
	if aid != 0 and int(_actor_by_id.get(aid, -1)) == iid:
		_actor_by_id.erase(aid)
	_actors.erase(iid)


func set_actor_body_type(actor: RigActor, body_type: String) -> void:
	if not is_instance_valid(actor):
		return
	var iid := actor.get_instance_id()
	if _actors.has(iid):
		(_actors[iid] as Dictionary)["body_type"] = _norm_token(body_type, "humanoid")


func set_actor_armour_material(actor: RigActor, armour_material: String) -> void:
	if not is_instance_valid(actor):
		return
	var iid := actor.get_instance_id()
	if _actors.has(iid):
		(_actors[iid] as Dictionary)["armour_material"] = _norm_token(armour_material, "flesh")


func set_actor_shield_material(actor: RigActor, shield_material: String) -> void:
	if not is_instance_valid(actor):
		return
	var iid := actor.get_instance_id()
	if _actors.has(iid):
		(_actors[iid] as Dictionary)["shield_material"] = _norm_token(shield_material, "")


func set_actor_default_surface(actor: RigActor, surface: int) -> void:
	if not is_instance_valid(actor):
		return
	var iid := actor.get_instance_id()
	if _actors.has(iid):
		(_actors[iid] as Dictionary)["default_surface"] = surface


func set_actor_surface_provider(actor: RigActor, provider: Callable) -> void:
	if not is_instance_valid(actor):
		return
	var iid := actor.get_instance_id()
	if _actors.has(iid):
		(_actors[iid] as Dictionary)["surface_provider"] = provider


func _resolve_actor_surface(actor: RigActor, rec: Dictionary, at: Vector3) -> int:
	if actor.in_water:
		return VoxelPalette.Surface.SEEP
	var prov: Callable = rec.get("surface_provider", Callable())
	if prov.is_valid():
		return int(prov.call(actor, at))
	if actor.has_meta(&"surface"):
		return int(actor.get_meta(&"surface"))
	return int(rec.get("default_surface", VoxelPalette.Surface.STONE))


func _resolve_actor_weapon_family(actor: RigActor) -> StringName:
	if actor.has_meta(&"audio_weapon_family"):
		var ov := String(actor.get_meta(&"audio_weapon_family")).strip_edges().to_lower()
		if ov != "":
			return StringName(ov)
	return actor.family


func _resolve_actor_armour_material(actor: RigActor, rec: Dictionary, hit_info: Dictionary = {}) -> String:
	var from_hit := String(hit_info.get("armour_material", "")).strip_edges().to_lower()
	if from_hit != "":
		return from_hit
	if actor.has_meta(&"armour_material"):
		var from_meta := String(actor.get_meta(&"armour_material")).strip_edges().to_lower()
		if from_meta != "":
			return from_meta
	return String(rec.get("armour_material", "flesh"))


func _on_actor_fsm_state_changed(from_s: ActionFSM.State, to_s: ActionFSM.State, iid: int) -> void:
	if not _actors.has(iid):
		return
	var rec: Dictionary = _actors[iid]
	var actor: RigActor = rec.get("actor", null)
	if not is_instance_valid(actor) or actor.fsm == null:
		return
	if to_s == ActionFSM.State.ACTIVE:
		var sid := actor.fsm.swing_id
		if int(rec["last_swing_id"]) == sid:
			return
		rec["last_swing_id"] = sid
		var fam := _resolve_actor_weapon_family(actor)
		var heavy := actor.fsm.heavy
		on_weapon_swing(fam, actor.global_position, heavy, _slot_for_actor(actor), actor.actor_id)
	elif to_s == ActionFSM.State.SHOVE and from_s != ActionFSM.State.SHOVE:
		on_weapon_swing(&"unarmed", actor.global_position, false, _slot_for_actor(actor), actor.actor_id)


## A blow that ends in the ground and the weapon drawn out of it ({point, heavy, slot}: RigActor._earth).
func _on_actor_beat(kind: StringName, info: Dictionary) -> void:
	if kind == &"earth_struck":
		deed("earth.bites", info["point"], int(info.get("slot", -1)), 0.92 if bool(info.get("heavy", false)) else 1.0)
	elif kind == &"earth_left":
		deed("earth.lets_go", info["point"], int(info.get("slot", -1)))


func _on_actor_noise(kind: StringName, at: Vector3, iid: int) -> void:
	if not _actors.has(iid):
		return
	var rec: Dictionary = _actors[iid]
	var actor: RigActor = rec.get("actor", null)
	if not is_instance_valid(actor):
		return
	var bank := _ensure_sound_bank()
	var slot := _slot_for_actor(actor)
	var pos := at if at.is_finite() else actor.global_position

	if kind == &"parry":
		var cue := weapon_parry_cue(_resolve_actor_weapon_family(actor))
		var p := _next_pitch("parry", slot, 1.0, 0.04)
		var r := bank.play_3d(cue, pos, SoundBank.BUS_SFX, bridge_seed, slot, p, 1.0)
		_record_bridge_event(&"parry", r, {"actor_id": actor.actor_id, "kind": kind})
		return

	if kind == &"block":
		var cue := _block_cue_for_actor(actor, rec)
		var p := _next_pitch("block", slot, 1.0, 0.05)
		var r := _play_people(cue, pos, slot, p, 0.0, {"material": "wood" if cue == &"impact_wood" else "metal", "family": actor.last_hit.get("family", ""), "kind": "block"})
		_record_bridge_event(&"block", r, {"actor_id": actor.actor_id, "kind": kind})
		return

	if kind == &"guard_break":
		var cue := _block_cue_for_actor(actor, rec)
		var p := _next_pitch("guard_break", slot, 0.80, 0.03)
		var r := _play_people(cue, pos, slot, p, 2.0, {"material": "wood" if cue == &"impact_wood" else "metal", "family": actor.last_hit.get("family", ""), "kind": "guard_break", "heavy": true})
		_record_bridge_event(&"guard_break", r, {"actor_id": actor.actor_id, "kind": kind})
		return

	if kind == &"disarm":
		var p := _next_pitch("disarm", slot, 1.18, 0.04)
		var r := bank.play_3d(&"clang_metal", pos, SoundBank.BUS_SFX, bridge_seed, slot, p, 0.0)
		_record_bridge_event(&"disarm", r, {"actor_id": actor.actor_id, "kind": kind})
		return

	if kind == &"dodge":
		var p := _next_pitch("dodge", slot, 1.12, 0.04)
		var r := bank.play_3d(&"thud_cloth", pos, SoundBank.BUS_SFX, bridge_seed, slot, p, -4.0)
		_record_bridge_event(&"dodge", r, {"actor_id": actor.actor_id, "kind": kind})
		return

	if BODY_DEEDS.has(kind):                    # he kneels, sits down, gets up
		deed(BODY_DEEDS[kind], pos, slot)
		return

	if kind == &"jump":
		var surf := _resolve_actor_surface(actor, rec, pos)
		var cue := _surface_cue(surf, &"step")
		var p := _next_pitch("jump", slot, 1.08, 0.04)
		var r := _play_people(cue, pos, slot, p, -3.0, {"actor": actor, "action": "jump"})
		_record_bridge_event(&"jump", r, {"actor_id": actor.actor_id, "surface": surf})
		return

	if kind == &"land":
		if actor.landing_impact > 0.0 and actor.landing_impact < SET_DOWN:
			return
		var surf := _resolve_actor_surface(actor, rec, pos)
		var cue := _surface_cue(surf, &"land")
		var p := _next_pitch("land", slot, 0.98, 0.04)
		var r := _play_people(cue, pos, slot, p, -1.0, {"actor": actor, "action": "land"})
		_record_bridge_event(&"land", r, {"actor_id": actor.actor_id, "surface": surf})
		return

	if String(kind).begins_with("rung_"):                      # one hold on a ladder or a rope: rung_iron, rung_wood, rung_rope
		deed("climb." + String(kind).trim_prefix("rung_"), pos, slot)
		return

	if kind in [&"slide_on", &"slide_off"]:                      # down a ladder with his soles outside the rails
		var was: Variant = rec.get("slides")
		if is_instance_valid(was):
			(was as LoopVoice).leave()
		rec["slides"] = deed_loop("climb.slides", actor) if kind == &"slide_on" else null
		return

	if String(kind).begins_with("hit_"):
		var hit_info: Dictionary = actor.last_hit if actor.last_hit is Dictionary else {}
		var hit_pos := pos
		var pt_v: Variant = hit_info.get("point", null)
		if pt_v is Vector3 and (pt_v as Vector3).is_finite():
			hit_pos = pt_v as Vector3
		if StringName(String(hit_info.get("kind", ""))) == &"shove":      # no edge met him, whatever the other has in his hand
			_shove_sound(hit_info.get("attacker") as RigActor, hit_pos, slot)
		else:
			var armour_mat := _resolve_actor_armour_material(actor, rec, hit_info)
			var hit_cue := armour_hit_cue(armour_mat)
			var p_hit := _next_pitch("hit:" + armour_mat, slot, 0.95 if bool(hit_info.get("heavy", false)) else 1.0, 0.05)
			var r_hit := _play_people(hit_cue, hit_pos, slot, p_hit, 1.0 if bool(hit_info.get("heavy", false)) else 0.0,
				{"material": armour_mat, "family": hit_info.get("family", ""), "heavy": bool(hit_info.get("heavy", false)), "on_hero": actor.is_player()})
			_record_bridge_event(&"hit", r_hit, {
				"actor_id": actor.actor_id,
				"armour_material": armour_mat,
				"zone": String(kind).substr(4),
			})
		# Play body hurt cue if actor survived this hit (fatal blows fire downed/died right after).
		# Whoever has a throat of his own (HeroVoice) cries out with that one: with both, he cried out twice at every blow.
		var survived := (actor.vitals == null) or (actor.vitals.hp > 0.0)
		if survived and not actor.get_node_or_null(^"HeroVoice") is HeroVoice:
			var btype := String(rec.get("body_type", "humanoid"))
			var hurt_cue := body_cue(btype, "hurt")
			var p_hurt := _next_pitch("hurt:" + btype, slot, 1.0, 0.05)
			var r_hurt := bank.play_3d(hurt_cue, pos, SoundBank.BUS_SFX, bridge_seed, slot, p_hurt, -0.5)
			_record_bridge_event(&"hurt", r_hurt, {"actor_id": actor.actor_id, "body_type": btype})


func _on_actor_hit_dealt(info: Dictionary, iid: int) -> void:
	if not _actors.has(iid):
		return
	var rec: Dictionary = _actors[iid]
	var attacker: RigActor = rec.get("actor", null)
	if not is_instance_valid(attacker):
		return
	# Avoid double-triggering when the struck defender is ALSO attached to this bridge.
	var tgt_v: Variant = info.get("target", null)
	if tgt_v is RigActor and is_instance_valid(tgt_v):
		if _actors.has((tgt_v as RigActor).get_instance_id()):
			return
	var bank := _ensure_sound_bank()
	var slot := _slot_for_actor(attacker)
	var result := StringName(info.get("result", &"hit"))
	var pt_v: Variant = info.get("point", attacker.global_position)
	var pos := pt_v as Vector3 if (pt_v is Vector3 and (pt_v as Vector3).is_finite()) else attacker.global_position

	if result == &"parried":
		var cue := weapon_parry_cue(_resolve_actor_weapon_family(attacker))
		var r := bank.play_3d(cue, pos, SoundBank.BUS_SFX, bridge_seed, slot, _next_pitch("parry", slot), 1.0)
		_record_bridge_event(&"parry", r, {"actor_id": attacker.actor_id})
	elif result == &"blocked" or result == &"guard_break":
		var mat := String(info.get("armour_material", "")).to_lower()
		var cue := &"impact_wood" if (mat == "gear.timber" or mat == "wood" or mat == "timber") else &"clang_metal"
		var pitch := 0.80 if result == &"guard_break" else 1.0
		var r := bank.play_3d(cue, pos, SoundBank.BUS_SFX, bridge_seed, slot, _next_pitch(String(result), slot, pitch), 1.5 if result == &"guard_break" else 0.0)
		_record_bridge_event(result, r, {"actor_id": attacker.actor_id})
	elif StringName(String(info.get("kind", ""))) == &"shove" and result in [&"hit", &"downed", &"killed"]:
		_shove_sound(attacker, pos, slot)
	elif result == &"hit" or result == &"downed" or result == &"killed":
		var armour_mat := String(info.get("armour_material", "flesh"))
		var cue := armour_hit_cue(armour_mat)
		var r := _play_people(cue, pos, slot, _next_pitch("hit_dealt", slot), 0.0, {"material": armour_mat, "family": attacker.family, "heavy": bool(info.get("heavy", false))})
		_record_bridge_event(&"hit", r, {"actor_id": attacker.actor_id, "armour_material": armour_mat})


func _on_actor_downed(_info: Dictionary, iid: int) -> void:
	_play_actor_defeat(iid, &"downed")


func _on_actor_died(iid: int) -> void:
	_play_actor_defeat(iid, &"death")


func _play_actor_defeat(iid: int, category: StringName) -> void:
	if not _actors.has(iid):
		return
	var rec: Dictionary = _actors[iid]
	var actor: RigActor = rec.get("actor", null)
	if not is_instance_valid(actor):
		return
	# Avoid firing both downed & death within the same instant if die() follows immediately.
	if category == &"death" and (_sim_clock - float(rec["last_down_clock"])) < 0.05 and float(rec["last_down_clock"]) >= 0.0:
		return
	rec["last_down_clock"] = _sim_clock
	var bank := _ensure_sound_bank()
	var slot := _slot_for_actor(actor)
	var btype := String(rec.get("body_type", "humanoid"))
	var cue := body_cue(btype, "death")
	var p := _next_pitch("death:" + btype, slot, 0.96 if category == &"downed" else 1.0, 0.04)
	var r := bank.play_3d(cue, actor.global_position, SoundBank.BUS_SFX, bridge_seed, slot, p, 0.0)
	_record_bridge_event(category, r, {"actor_id": actor.actor_id, "body_type": btype})


## Direct trigger for weapon swings (also called by RigActor FSM hook).
func on_weapon_swing(
	family: StringName,
	pos: Vector3,
	heavy: bool = false,
	slot: int = -1,
	actor_id: int = 0
) -> Dictionary:
	var bank := _ensure_sound_bank()
	var eff_slot := _active_slot if slot < 0 else slot
	var cue := weapon_swing_cue(family)
	var base_p := 0.90 if heavy else 1.0
	var pitch := _next_pitch("swing:" + String(family), eff_slot, base_p, 0.04)
	var vol_db := 1.5 if heavy else 0.0
	var r := bank.play_3d(cue, pos, SoundBank.BUS_SFX, bridge_seed, eff_slot, pitch, vol_db)
	return _record_bridge_event(&"swing", r, {"family": family, "heavy": heavy, "actor_id": actor_id, "pitch": pitch})


## P3 combat-feel: one layer of a layered combat sound (CombatImpactFeel.audio / whoosh): any catalogue cue at a
## pitch and volume. The layers of one blow are played together; SoundBank throttles a cue that repeats too fast.
func play_layer(cue: StringName, pos: Vector3, slot: int = -1, pitch: float = 1.0, vol_db: float = 0.0) -> Dictionary:
	var bank := _ensure_sound_bank()
	var eff_slot := _active_slot if slot < 0 else slot
	var p := _next_pitch("layer:" + String(cue), eff_slot, pitch, 0.03)
	var r := bank.play_3d(cue, pos, SoundBank.BUS_SFX, bridge_seed, eff_slot, p, vol_db) if blow.is_empty() else _play_people(cue, pos, eff_slot, p, vol_db, blow)
	return _record_bridge_event(&"layer", r, {"cue": cue, "pitch": p})


## A deed (game/audio/deed_sounds.json: a tree that goes, a horse that throws him, a rung). `max_distance` as far as it is
## heard; with `jitter` 0.0 at exactly this pitch, for a sound that must end when the thing ends. Category &"deed".
func play_deed(cue: StringName, pos: Vector3, slot: int = -1, pitch: float = 1.0, vol_db: float = 0.0, max_distance: float = 30.0, jitter: float = 0.03) -> Dictionary:
	var bank := _ensure_sound_bank()
	var eff_slot := _active_slot if slot < 0 else slot
	var p := pitch if jitter <= 0.0 else _next_pitch("deed:" + String(cue), eff_slot, pitch, jitter)
	var r := bank.play_3d(cue, pos, SoundBank.BUS_SFX, bridge_seed, eff_slot, p, vol_db, max_distance)
	return _record_bridge_event(&"deed", r, {"cue": cue, "pitch": p, "vol_db": vol_db})


## A deed by its row in data/audio/deeds.json ("shove.board"); {} when there is none.
func deed(when: String, pos: Vector3, slot: int = -1, pitch: float = 1.0, vol_db: float = 0.0) -> Dictionary:
	var row: Array = _deeds.get(when, [])
	return play_deed(StringName(String(row[0])), pos, slot, pitch, float(row[1]) + vol_db, float(row[2])) if row.size() >= 3 else {}


## The deed `when` in the scene `host` (whoever has an `audio_bridge`), at `pos` or, without one, at breast height of the hero
## it shows. {} where the scene has no bridge: nothing is owed there.
static func told(host: Node, when: String, pos := Vector3.INF) -> Dictionary:
	var b := _of(host)
	if b == null:
		return {}
	if not pos.is_finite():
		var who: Variant = host.get(&"player_actor")
		if not (who is Node3D and is_instance_valid(who)):
			return {}
		pos = (who as Node3D).global_position + Vector3.UP
	return b.deed(when, pos)


## The same for a deed that goes on, under `at`; null where nothing is owed.
static func told_loop(host: Node, when: String, at: Node) -> LoopVoice:
	var b := _of(host)
	return b.deed_loop(when, at) if b != null else null


static func _of(host: Node) -> WorldAudioBridge:
	var b: Variant = host.get(&"audio_bridge") if host != null and is_instance_valid(host) else null
	return b as WorldAudioBridge if b is WorldAudioBridge and is_instance_valid(b) else null


## A deed that goes on (LoopVoice under `at`): the caller ends it with leave(). null when there is no row.
func deed_loop(when: String, at: Node) -> LoopVoice:
	var row: Array = _deeds.get(when, [])
	return LoopVoice.at(at, _ensure_sound_bank(), StringName(String(row[0])), float(row[2]), float(row[1])) if row.size() >= 3 else null


## What a shove meets a body with: the shield on the arm that gives it, else shoulder and palms.
func _shove_sound(by: RigActor, pos: Vector3, slot: int) -> void:
	var board := by != null and is_instance_valid(by) and not by.arm_shield().is_empty()
	if board and by is EncounterActor:
		board = StringName(String((by as EncounterActor).spec.get("seg", ""))) != EncounterActor.SEG_FOOT      # (he may kick)
	deed("shove.board" if board else "shove.hands", pos, slot)


## mount-b: a horse's sound (HorseVoice: a hoof by gait and ground, the gallop's breath, a snort, a neigh). Exact cue
## names from game/audio/mount_sounds.json (played from disk by name); `max_distance` lets a neigh carry further
## than a footfall. Recorded as category &"mount" with the cue.
func on_mount_sound(cue: StringName, pos: Vector3, slot: int = -1, vol_db: float = 0.0, max_distance: float = 24.0,
		pitch: float = 1.0, jitter: float = 0.04) -> Dictionary:
	var bank := sound_bank if (sound_bank != null and not sound_bank._entries.is_empty()) else _ensure_sound_bank()
	var eff_slot := _active_slot if slot < 0 else slot
	var p := _next_mount_pitch(cue, eff_slot, pitch, jitter)
	var r := bank.play_3d(cue, pos, SoundBank.BUS_SFX, bridge_seed, eff_slot, p, vol_db, max_distance)
	var rec := r.duplicate(false)
	rec["category"] = &"mount"
	rec["cue"] = cue
	rec["pitch"] = p
	rec["vol_db"] = vol_db
	_push_event_log(rec)
	bridge_event.emit(rec)
	return rec


## creatures: an animal's call or footfall (CreatureVoices). Exact cue names from game/audio/creature_sounds.json; the
## caption goes with it through SoundBank (its settings hold). Recorded as category &"animal".
func on_animal_sound(cue: StringName, pos: Vector3, slot: int, vol_db: float, max_distance: float, pitch: float, caption := "") -> Dictionary:
	var bank := _ensure_sound_bank()
	var eff_slot := _active_slot if slot < 0 else slot
	var p := _next_pitch("animal:" + String(cue), eff_slot, pitch, 0.025)
	var r := bank.play_3d(cue, pos, SoundBank.BUS_SFX, bridge_seed, eff_slot, p, vol_db, max_distance, caption)
	return _record_bridge_event(&"animal", r, {"cue": cue, "pitch": p, "vol_db": vol_db})


## Direct trigger for combat armour impacts (and optional target body hurt cue).
func on_combat_hit(
	armour_material: String,
	pos: Vector3,
	slot: int = -1,
	body_type: String = ""
) -> Dictionary:
	var bank := _ensure_sound_bank()
	var eff_slot := _active_slot if slot < 0 else slot
	var cue := armour_hit_cue(armour_material)
	var r := _play_people(cue, pos, eff_slot, _next_pitch("hit:" + armour_material, eff_slot), 0.0, {"material": armour_material})
	var out := _record_bridge_event(&"hit", r, {"armour_material": armour_material})
	if body_type.strip_edges() != "":
		var hcue := body_cue(body_type, "hurt")
		var rh := bank.play_3d(hcue, pos, SoundBank.BUS_SFX, bridge_seed, eff_slot, _next_pitch("hurt:" + body_type, eff_slot), -0.5)
		_record_bridge_event(&"hurt", rh, {"body_type": body_type})
	return out


## Direct trigger for steel-on-steel weapon parry deflections.
func on_combat_parry(
	family: StringName = &"blade",
	pos: Vector3 = Vector3.ZERO,
	slot: int = -1,
	actor_id: int = 0
) -> Dictionary:
	var bank := _ensure_sound_bank()
	var eff_slot := _active_slot if slot < 0 else slot
	var cue := weapon_parry_cue(family)
	var p := _next_pitch("parry:" + String(family), eff_slot, 1.0, 0.04)
	var r := bank.play_3d(cue, pos, SoundBank.BUS_SFX, bridge_seed, eff_slot, p, 1.0)
	return _record_bridge_event(&"parry", r, {"family": family, "actor_id": actor_id, "pitch": p})


## Direct trigger for shield / weapon block & guard-break clashes (metal vs timber).
func on_combat_block(
	shield_material: String = "metal",
	pos: Vector3 = Vector3.ZERO,
	guard_break: bool = false,
	slot: int = -1,
	actor_id: int = 0
) -> Dictionary:
	var bank := _ensure_sound_bank()
	var eff_slot := _active_slot if slot < 0 else slot
	var mat := _norm_token(shield_material, "metal")
	var cue := &"impact_wood" if (mat in ["gear.timber", "timber", "wood", "oak"]) else &"clang_metal"
	var base_p := 0.80 if guard_break else 1.0
	var p := _next_pitch("block:" + mat, eff_slot, base_p, 0.04)
	var vol_db := 2.0 if guard_break else 0.0
	var r := _play_people(cue, pos, eff_slot, p, vol_db, {"material": mat, "kind": "guard_break" if guard_break else "block"})
	var cat := &"guard_break" if guard_break else &"block"
	return _record_bridge_event(cat, r, {"shield_material": mat, "actor_id": actor_id, "pitch": p})


## Direct trigger for actor hurt or death vocalization by body plan (`humanoid`, `beast`, `spirit`, etc.).
func on_actor_vocal(
	body_type: String,
	phase: String = "hurt",
	pos: Vector3 = Vector3.ZERO,
	slot: int = -1,
	actor_id: int = 0
) -> Dictionary:
	var bank := _ensure_sound_bank()
	var eff_slot := _active_slot if slot < 0 else slot
	var norm_body := _norm_token(body_type, "humanoid")
	var norm_phase := "death" if phase.strip_edges().to_lower() == "death" else "hurt"
	var cue := body_cue(norm_body, norm_phase)
	var p := _next_pitch("%s:%s" % [norm_phase, norm_body], eff_slot, 1.0, 0.04)
	var r := bank.play_3d(cue, pos, SoundBank.BUS_SFX, bridge_seed, eff_slot, p, 0.0)
	var cat := &"death" if norm_phase == "death" else &"hurt"
	return _record_bridge_event(cat, r, {"body_type": norm_body, "phase": norm_phase, "actor_id": actor_id, "pitch": p})


## Direct trigger for medieval UI panel, ledger click, silver coin, notice bell, unlock & parchment foley.
func on_ui_event(
	action: StringName,
	slot: int = -1,
	volume_db: float = 0.0
) -> Dictionary:
	var bank := _ensure_sound_bank()
	var eff_slot := _active_slot if slot < 0 else slot
	var cue := ui_foley_cue(action)
	var p := _next_pitch("ui:" + String(cue), eff_slot, 1.0, 0.025)
	var r := bank.play_ui(cue, bridge_seed, eff_slot, SoundBank.BUS_SFX, volume_db, p)
	return _record_bridge_event(&"ui_foley", r, {"action": action, "pitch": p})


## Direct trigger for MatterSim elemental reactions (`ignition`, `fire_spread`, `quench_steam`, `freeze`, `electric_arc`, `corrosion`, `sanctity_ward`).
func on_matter_reaction(reaction: StringName, pos: Vector3, slot: int = -1) -> Dictionary:
	return on_fire_event(reaction, pos, slot)


## Direct trigger for actor footstep / landing foley on a given VoxelPalette.Surface.
func on_footstep(actor: RigActor, surface_override: int = -1, action: StringName = &"step") -> Dictionary:
	if not is_instance_valid(actor):
		return {"ok": false}
	var bank := _ensure_sound_bank()
	var iid := actor.get_instance_id()
	var rec: Dictionary = _actors.get(iid, {})
	var pos := actor.global_position
	var surf := surface_override if surface_override >= 0 else _resolve_actor_surface(actor, rec, pos)
	var cue := _surface_cue(surf, action)
	var slot := _slot_for_actor(actor)
	var vol_db := -4.0
	if action == &"step":
		if actor.crouched:
			vol_db = -8.0
		elif actor.sprint:
			vol_db = -1.5
	elif action == &"land":
		vol_db = -1.0
	var p := _next_pitch("foot:" + String(cue), slot, 1.0, 0.05)
	var r := _play_people(cue, pos, slot, p, vol_db, {"actor": actor, "action": String(action)})
	return _record_bridge_event(&"footstep" if action == &"step" else &"land", r, {
		"actor_id": actor.actor_id,
		"surface": surf,
		"action": action,
	})


# ==============================================================================
# 2. MagicSystem Spell Cast & Impact Bridge
# ==============================================================================

## Connects a live MagicSystem (cast release, impact, backlash, fizzle/gutter tells)
## per spell school cleanly to SoundBank.
func attach_magic(magic: MagicSystem) -> bool:
	if magic == null:
		return false
	_ensure_sound_bank()
	for rec: Dictionary in _magic_records:
		if rec["magic"] == magic:
			return true

	var cb_release := _on_magic_cast_released.bind(magic)
	var cb_impact := _on_magic_impact.bind(magic)
	var cb_backlash := _on_magic_backlash.bind(magic)
	var cb_tell := _on_magic_tell.bind(magic)

	magic.cast_released.connect(cb_release)
	magic.impact.connect(cb_impact)
	magic.backlash.connect(cb_backlash)
	magic.tell.connect(cb_tell)

	_magic_records.append({
		"magic": magic,
		"cb_release": cb_release,
		"cb_impact": cb_impact,
		"cb_backlash": cb_backlash,
		"cb_tell": cb_tell,
	})
	return true


func detach_magic(magic: MagicSystem) -> void:
	if magic == null:
		return
	for i in range(_magic_records.size() - 1, -1, -1):
		var rec: Dictionary = _magic_records[i]
		if rec["magic"] == magic:
			_disconnect_magic_record(rec)
			_magic_records.remove_at(i)


func _disconnect_magic_record(rec: Dictionary) -> void:
	var magic: MagicSystem = rec.get("magic", null)
	if magic == null:
		return
	var cb_release: Callable = rec["cb_release"]
	var cb_impact: Callable = rec["cb_impact"]
	var cb_backlash: Callable = rec["cb_backlash"]
	var cb_tell: Callable = rec["cb_tell"]
	if magic.cast_released.is_connected(cb_release):
		magic.cast_released.disconnect(cb_release)
	if magic.impact.is_connected(cb_impact):
		magic.impact.disconnect(cb_impact)
	if magic.backlash.is_connected(cb_backlash):
		magic.backlash.disconnect(cb_backlash)
	if magic.tell.is_connected(cb_tell):
		magic.tell.disconnect(cb_tell)


func _on_magic_cast_released(actor_id: int, spell: String, origin: Vector3, _dir: Vector3, magic: MagicSystem) -> void:
	var school := "heat"
	if magic != null and magic.data != null:
		var row := magic.data.spell(spell)
		if not row.is_empty():
			school = String(row.get("substance", row.get("school", "heat")))
	var slot := _slot_for_actor_id(actor_id)
	on_spell_event(school, "cast", origin, slot, spell, actor_id)


func _on_magic_impact(actor_id: int, spell: String, point: Vector3, hit_actor: int, substance: String, _magic: MagicSystem) -> void:
	var slot := _slot_for_actor_id(actor_id)
	on_spell_event(substance, "impact", point, slot, spell, actor_id, hit_actor)


func _on_magic_backlash(actor_id: int, substance: String, magic: MagicSystem) -> void:
	var pos := Vector3.ZERO
	if magic != null and magic.actors != null:
		pos = magic.actors.position_of(actor_id)
	var slot := _slot_for_actor_id(actor_id)
	var bank := _ensure_sound_bank()
	var cue := spell_cue(substance, "impact")
	var p := _next_pitch("backlash:" + substance, slot, 0.84, 0.04)
	var r := bank.play_3d(cue, pos, SoundBank.BUS_SFX, bridge_seed, slot, p, 1.5)
	_record_bridge_event(&"spell_backlash", r, {"actor_id": actor_id, "school": normalize_spell_school(substance)})


func _on_magic_tell(kind: StringName, pos: Vector3, substance: String, _magic: MagicSystem) -> void:
	# cast / impact / backlash are handled via their richer dedicated signals above.
	if kind == &"fizzle" or kind == &"gutter":
		var bank := _ensure_sound_bank()
		var p := _next_pitch("spell_fizzle:" + substance, _active_slot, 1.24, 0.05)
		var r := bank.play_3d(&"matter_quench_steam", pos, SoundBank.BUS_SFX, bridge_seed, _active_slot, p, -5.0)
		_record_bridge_event(&"spell_tell", r, {"kind": kind, "school": normalize_spell_school(substance)})


## Direct spell cast/impact trigger supporting both canonical substances and theme aliases
## (flame/fire, frost, storm, shadow, ward, heal, earth, water, air, mind).
func on_spell_event(
	school: String,
	phase: String,
	pos: Vector3,
	slot: int = -1,
	spell_id: String = "",
	actor_id: int = 0,
	hit_actor: int = 0
) -> Dictionary:
	var bank := _ensure_sound_bank()
	var eff_slot := _active_slot if slot < 0 else slot
	var norm_school := normalize_spell_school(school)
	var norm_phase := "impact" if phase.strip_edges().to_lower() == "impact" else "cast"
	var cue := spell_cue(norm_school, norm_phase)
	var p := _next_pitch("spell:%s:%s" % [norm_school, norm_phase], eff_slot, 1.0, 0.04)
	var r := bank.play_3d(cue, pos, SoundBank.BUS_SFX, bridge_seed, eff_slot, p, 0.0)
	var cat := &"spell_impact" if norm_phase == "impact" else &"spell_cast"
	return _record_bridge_event(cat, r, {
		"school": norm_school,
		"raw_school": school,
		"phase": norm_phase,
		"spell": spell_id,
		"actor_id": actor_id,
		"hit_actor": hit_actor,
	})


# ==============================================================================
# 3. SwimController Water Entry, Submerge Dip, Surface Gasp & Swim Strokes
# ==============================================================================

## Connects a SwimController (and optionally registers `actor` for position + swim stroke cadence).
## Safe to call multiple times on the same SwimController for multiple multiplayer actors!
func attach_swim(swim: SwimController, actor: RigActor = null) -> bool:
	if swim == null:
		return false
	_ensure_sound_bank()
	var swim_iid := swim.get_instance_id()
	var already := false
	for rec: Dictionary in _swim_records:
		if rec["swim"] == swim:
			already = true
			break
	if not already:
		var cb_enter := _on_swim_entered.bind(swim_iid)
		var cb_exit := _on_swim_exited.bind(swim_iid)
		var cb_breath := _on_swim_breath_changed.bind(swim_iid)
		var cb_drown := _on_swim_drowned.bind(swim_iid)
		swim.entered_water.connect(cb_enter)
		swim.exited_water.connect(cb_exit)
		swim.breath_changed.connect(cb_breath)
		swim.drowned.connect(cb_drown)
		_swim_records.append({
			"swim": swim,
			"swim_iid": swim_iid,
			"cb_enter": cb_enter,
			"cb_exit": cb_exit,
			"cb_breath": cb_breath,
			"cb_drown": cb_drown,
		})
		_swim_actors[swim_iid] = [] as Array[RigActor]

	if is_instance_valid(actor):
		var list: Array = _swim_actors[swim_iid]
		if not (actor in list):
			list.append(actor)
		var sk := SwimController.actor_key(actor.slot, actor.actor_id)
		var cur_st := swim.state_of(sk) if SwimController.is_valid_slot(sk) else swim.npc_state_of(actor.actor_id)
		if not cur_st.is_empty():
			_swim_head_under[sk] = bool(cur_st.get("head_under", false))
	return true


func detach_swim(swim: SwimController) -> void:
	if swim == null:
		return
	for i in range(_swim_records.size() - 1, -1, -1):
		var rec: Dictionary = _swim_records[i]
		if rec["swim"] == swim:
			_disconnect_swim_record(rec)
			_swim_actors.erase(int(rec["swim_iid"]))
			_swim_records.remove_at(i)


func _disconnect_swim_record(rec: Dictionary) -> void:
	var swim: SwimController = rec.get("swim", null)
	if swim == null:
		return
	var cb_enter: Callable = rec["cb_enter"]
	var cb_exit: Callable = rec["cb_exit"]
	var cb_breath: Callable = rec["cb_breath"]
	var cb_drown: Callable = rec["cb_drown"]
	if swim.entered_water.is_connected(cb_enter):
		swim.entered_water.disconnect(cb_enter)
	if swim.exited_water.is_connected(cb_exit):
		swim.exited_water.disconnect(cb_exit)
	if swim.breath_changed.is_connected(cb_breath):
		swim.breath_changed.disconnect(cb_breath)
	if swim.drowned.is_connected(cb_drown):
		swim.drowned.disconnect(cb_drown)


func _find_swimmer_actor(swim_iid: int, slot_key: int) -> RigActor:
	var list: Array = _swim_actors.get(swim_iid, [])
	for a_v: Variant in list:
		if is_instance_valid(a_v):
			var a := a_v as RigActor
			if SwimController.actor_key(a.slot, a.actor_id) == slot_key or (slot_key >= 0 and a.slot == slot_key):
				return a
	for rec_v: Variant in _actors.values():
		var rec: Dictionary = rec_v
		var a: RigActor = rec.get("actor", null)
		if is_instance_valid(a) and (SwimController.actor_key(a.slot, a.actor_id) == slot_key or (slot_key >= 0 and a.slot == slot_key)):
			return a
	return null


## A hand goes into the water: heard where and when it does (RigActor.stroke_n), as hard as it goes in.
func _swim_stroke(actor: RigActor, heard: int) -> int:
	if actor.stroke_n == heard:
		return heard
	var slot := _slot_for_actor(actor)
	var p := _next_pitch("swim_stroke", slot, lerpf(1.04, 0.92, actor.stroke_k), 0.05)
	var r := _ensure_sound_bank().play_3d(&"step_water", actor.stroke_at, SoundBank.BUS_SFX, bridge_seed, slot, p, lerpf(-14.0, -3.5, actor.stroke_k))
	_record_bridge_event(&"swim_stroke", r, {"actor_id": actor.actor_id})
	return actor.stroke_n


func _slot_from_swim_key(slot_key: int) -> int:
	return slot_key if SwimController.is_valid_slot(slot_key) else _active_slot


func _on_swim_entered(slot_key: int, pos: Vector3, _swim_iid: int) -> void:
	var bank := _ensure_sound_bank()
	var slot := _slot_from_swim_key(slot_key)
	_swim_head_under[slot_key] = false
	var p := _next_pitch("water_enter", slot, 1.0, 0.05)
	var r := bank.play_3d(&"water_splash", pos, SoundBank.BUS_SFX, bridge_seed, slot, p, 0.0)
	_record_bridge_event(&"water_enter", r, {"swim_key": slot_key})


func _on_swim_exited(slot_key: int, pos: Vector3, _swim_iid: int) -> void:
	var bank := _ensure_sound_bank()
	var slot := _slot_from_swim_key(slot_key)
	if bool(_submerged_slots.get(slot_key, false)):
		_set_slot_submerged(slot_key, false)
	_swim_head_under[slot_key] = false
	var p := _next_pitch("water_exit", slot, 1.04, 0.04)
	var r := bank.play_3d(&"water_surface", pos, SoundBank.BUS_SFX, bridge_seed, slot, p, -2.5)
	_record_bridge_event(&"water_exit", r, {"swim_key": slot_key})


func _on_swim_breath_changed(slot_key: int, breath: float, head_under: bool, swim_iid: int) -> void:
	var prev := bool(_swim_head_under.get(slot_key, false))
	if head_under == prev:
		return
	_swim_head_under[slot_key] = head_under
	var bank := _ensure_sound_bank()
	var slot := _slot_from_swim_key(slot_key)
	var swimmer := _find_swimmer_actor(swim_iid, slot_key)
	var pos := swimmer.global_position if is_instance_valid(swimmer) else Vector3.ZERO
	if head_under:
		_set_slot_submerged(slot_key, true)
		var p_sub := _next_pitch("water_submerge", slot, 0.96, 0.04)
		var r_sub := bank.play_3d(&"water_submerge", pos, SoundBank.BUS_SFX, bridge_seed, slot, p_sub, 0.0)
		_record_bridge_event(&"water_submerge", r_sub, {"swim_key": slot_key, "breath": breath})
	else:
		_set_slot_submerged(slot_key, false)
		var gasped := breath < 85.0
		var p_surf := _next_pitch("water_surface", slot, 1.05 if gasped else 1.0, 0.04)
		var r_surf := bank.play_3d(&"water_surface", pos, SoundBank.BUS_SFX, bridge_seed, slot, p_surf, 0.5 if gasped else -0.5)
		_record_bridge_event(&"water_surface", r_surf, {"swim_key": slot_key, "breath": breath, "gasp": gasped})


func _on_swim_drowned(slot_key: int, swim_iid: int) -> void:
	var bank := _ensure_sound_bank()
	var slot := _slot_from_swim_key(slot_key)
	var swimmer := _find_swimmer_actor(swim_iid, slot_key)
	var pos := swimmer.global_position if is_instance_valid(swimmer) else Vector3.ZERO
	var btype := "humanoid"
	if is_instance_valid(swimmer) and _actors.has(swimmer.get_instance_id()):
		btype = String((_actors[swimmer.get_instance_id()] as Dictionary).get("body_type", "humanoid"))
	var cue := body_cue(btype, "hurt")
	var r := bank.play_3d(cue, pos, SoundBank.BUS_SFX, bridge_seed, slot, _next_pitch("drowned", slot, 0.88), 0.5)
	_record_bridge_event(&"water_drown", r, {"swim_key": slot_key, "body_type": btype})


func _set_slot_submerged(slot_key: int, submerged: bool) -> void:
	if bool(_submerged_slots.get(slot_key, false)) == submerged:
		return
	if submerged:
		_submerged_slots[slot_key] = true
	else:
		_submerged_slots.erase(slot_key)
	_update_submerge_audio_dip()
	submerge_changed.emit(slot_key, submerged)


func is_submerged(slot_key: int) -> bool:
	return bool(_submerged_slots.get(slot_key, false))


func submerge_dip_active() -> bool:
	return not _submerge_fx.is_empty()


func _update_submerge_audio_dip() -> void:
	var listener_under := bool(_submerged_slots.get(_active_slot, false))
	if listener_under:
		_apply_submerge_filter()
	else:
		_clear_submerge_filter()


func _apply_submerge_filter() -> void:
	var bank := _ensure_sound_bank()
	bank.ensure_buses()
	for bus_name: StringName in [SoundBank.BUS_AMBIENCE, SoundBank.BUS_SFX]:
		if _submerge_fx.has(bus_name):
			continue
		var idx := AudioServer.get_bus_index(bus_name)
		if idx == -1:
			continue
		var lpf := AudioEffectLowPassFilter.new()
		lpf.cutoff_hz = SUBMERGE_CUTOFF_HZ
		lpf.resonance = SUBMERGE_RESONANCE
		AudioServer.add_bus_effect(idx, lpf)
		_submerge_fx[bus_name] = lpf


func _clear_submerge_filter() -> void:
	if _submerge_fx.is_empty():
		return
	for bus_name: StringName in _submerge_fx.keys():
		var fx: AudioEffect = _submerge_fx[bus_name]
		var idx := AudioServer.get_bus_index(bus_name)
		if idx == -1:
			continue
		var cnt := AudioServer.get_bus_effect_count(idx)
		for ei in range(cnt - 1, -1, -1):
			if AudioServer.get_bus_effect(idx, ei) == fx:
				AudioServer.remove_bus_effect(idx, ei)
				break
	_submerge_fx.clear()


# ==============================================================================
# 4. MatterWatch Fire Ignition, Spread Crackle & Douse Steam Bridge
# ==============================================================================

## Connects a live MatterWatch (fire ignition, active spread crackle, fire out douse steam,
## building damage, opening cleared) cleanly to SoundBank.
func attach_matter_watch(watch: MatterWatch) -> bool:
	if watch == null:
		return false
	_ensure_sound_bank()
	for rec: Dictionary in _matter_records:
		if rec["watch"] == watch:
			return true

	var cb_started := _on_matter_fire_started.bind(watch)
	var cb_out := _on_matter_fire_out.bind(watch)
	var cb_damaged := _on_matter_building_damaged.bind(watch)
	var cb_opened := _on_matter_route_opened.bind(watch)

	watch.fire_started.connect(cb_started)
	watch.fire_out.connect(cb_out)
	watch.building_damaged.connect(cb_damaged)
	watch.route_opened.connect(cb_opened)

	_matter_records.append({
		"watch": watch,
		"cb_started": cb_started,
		"cb_out": cb_out,
		"cb_damaged": cb_damaged,
		"cb_opened": cb_opened,
	})
	return true


func detach_matter_watch(watch: MatterWatch) -> void:
	if watch == null:
		return
	var prefix := "%d:" % watch.get_instance_id()
	for k: String in _active_fires.keys():
		if k.begins_with(prefix):
			_active_fires.erase(k)
	for i in range(_matter_records.size() - 1, -1, -1):
		var rec: Dictionary = _matter_records[i]
		if rec["watch"] == watch:
			_disconnect_matter_record(rec)
			_matter_records.remove_at(i)


func _disconnect_matter_record(rec: Dictionary) -> void:
	var watch: MatterWatch = rec.get("watch", null)
	if watch == null:
		return
	var cb_started: Callable = rec["cb_started"]
	var cb_out: Callable = rec["cb_out"]
	var cb_damaged: Callable = rec["cb_damaged"]
	var cb_opened: Callable = rec["cb_opened"]
	if watch.fire_started.is_connected(cb_started):
		watch.fire_started.disconnect(cb_started)
	if watch.fire_out.is_connected(cb_out):
		watch.fire_out.disconnect(cb_out)
	if watch.building_damaged.is_connected(cb_damaged):
		watch.building_damaged.disconnect(cb_damaged)
	if watch.route_opened.is_connected(cb_opened):
		watch.route_opened.disconnect(cb_opened)


func _on_matter_fire_started(fire: Dictionary, watch: MatterWatch) -> void:
	var pos_v: Variant = fire.get("pos", Vector3.ZERO)
	var pos := pos_v as Vector3 if (pos_v is Vector3 and (pos_v as Vector3).is_finite()) else Vector3.ZERO
	var agent := int(fire.get("agent", 0))
	var slot := _slot_for_actor_id(agent)
	var fkey := "%d:%d" % [watch.get_instance_id(), int(fire.get("id", 0))]
	var c := watch.region.cell_of(pos) if watch.region != null else Vector3i.ZERO
	_active_fires[fkey] = {"pos": pos, "acc": 0.0, "slot": slot, "stuff": _matter_ctx("burn", watch, {"from": c - Vector3i.ONE * 5, "to": c + Vector3i.ONE * 5}).get("stuff", "")}
	on_fire_event(&"ignite", pos, slot)


func _on_matter_fire_out(fire: Dictionary, watch: MatterWatch) -> void:
	var pos_v: Variant = fire.get("pos", Vector3.ZERO)
	var pos := pos_v as Vector3 if (pos_v is Vector3 and (pos_v as Vector3).is_finite()) else Vector3.ZERO
	var fkey := "%d:%d" % [watch.get_instance_id(), int(fire.get("id", 0))]
	_active_fires.erase(fkey)
	var agent := int(fire.get("agent", 0))
	var slot := _slot_for_actor_id(agent)
	on_fire_event(&"douse", pos, slot)


func _on_matter_building_damaged(bname: StringName, footprint: Dictionary, watch: MatterWatch) -> void:
	var pos := _box_centre_world(watch, footprint)
	var r := _play_people(&"impact_wood", pos, _active_slot, _next_pitch("bldg_dmg", _active_slot, 0.85), 0.5, _matter_ctx("break", watch, footprint))
	_record_bridge_event(&"matter_damage", r, {"name": bname})


func _on_matter_route_opened(oname: StringName, opening: Dictionary, watch: MatterWatch) -> void:
	var pos := _box_centre_world(watch, opening)
	var r := _play_people(&"impact_wood", pos, _active_slot, _next_pitch("route_open", _active_slot, 0.92), 0.0, _matter_ctx("break", watch, opening))
	_record_bridge_event(&"matter_opening", r, {"name": oname})


## What a box of matter is made of, for PeopleVoice (nothing is looked up where it does not stand).
func _matter_ctx(what: String, watch: MatterWatch, box: Dictionary) -> Dictionary:
	if people == null or not is_instance_valid(people) or not (box.get("from") is Vector3i and box.get("to") is Vector3i):
		return {"what": what}
	return {"what": what, "stuff": PeopleEars.stuff_in(watch.region, box["from"], box["to"], ((people.get(&"cfg") as Dictionary).get("stuff", {}) as Dictionary).get(what, {}))}


static func _box_centre_world(watch: MatterWatch, box: Dictionary) -> Vector3:
	if watch != null and watch.region != null and box.has("from") and box.has("to"):
		var a: Vector3i = box["from"]
		var b: Vector3i = box["to"]
		return watch.region.cell_to_world(Vector3(a + b) * 0.5)
	return Vector3.ZERO


## Direct MatterSim fire/reaction trigger (`ignite`, `spread`, `douse`, `freeze`, `arc`, `corrode`, `ward`).
func on_fire_event(kind: StringName, pos: Vector3, slot: int = -1, stuff := "") -> Dictionary:
	var bank := _ensure_sound_bank()
	var eff_slot := _active_slot if slot < 0 else slot
	var norm_kind := StringName(String(kind).strip_edges().to_lower())
	var cue: StringName = FIRE_EVENT_CUES.get(norm_kind, &"matter_ignite")
	var safe_pos := pos if pos.is_finite() else Vector3.ZERO
	var p := _next_pitch("matter:" + String(norm_kind), eff_slot, 1.0, 0.05)
	var r := _play_people(cue, safe_pos, eff_slot, p, 0.0, {"what": "burn", "stuff": stuff}) if stuff != "" and cue == &"matter_fire_spread" else bank.play_3d(cue, safe_pos, SoundBank.BUS_SFX, bridge_seed, eff_slot, p, 0.0)
	return _record_bridge_event(&"matter_fire", r, {"kind": norm_kind})


# ==============================================================================
# 5. MaterialAudio Bridge Delegation
# ==============================================================================

func attach_material_audio(ma: MaterialAudio) -> bool:
	if ma == null:
		return false
	var bank := _ensure_sound_bank()
	bank.bridge_material_audio(ma)
	bank.body_fn = body_at
	if not (ma in _material_audios):
		_material_audios.append(ma)
	return true


## The chest of slot `slot`'s own body, null when none is attached.
func body_at(slot: int) -> Variant:
	for rec: Dictionary in _actors.values():
		var a: Variant = rec.get("actor")
		if is_instance_valid(a) and (a as RigActor).is_inside_tree() and (a as RigActor).is_player() and (a as RigActor).slot == slot:
			return (a as RigActor).global_position + Vector3.UP
	return null


func detach_material_audio(ma: MaterialAudio) -> void:
	if ma == null:
		return
	if is_instance_valid(sound_bank):
		sound_bank.unbridge_material_audio(ma)
	_material_audios.erase(ma)


# ==============================================================================
# 6. Outdoor & Underground Biome Ambience Crossfade
# ==============================================================================

## While the world's own places sound (WorldSound's layer), the one bed a family has gives way: the biome is still
## remembered and reported, and the bed sounds again from the next call after the layer has gone.
func give_way_to_places(yes: bool) -> void:
	if yes and not _places_sound and is_instance_valid(sound_bank):
		sound_bank.set_ambience(&"", 1.5, bridge_seed, _active_slot, SoundBank.DEFAULT_AMBIENCE_DB)
	_places_sound = yes


## Resolves a biome id (from data/biomes/_index.json), biome family, or amb_* cue name
## and smoothly crossfades SoundBank's Ambience bed.
func set_biome_ambience(biome_id: String, fade_sec: float = 2.0, volume_db: float = -6.0) -> Dictionary:
	var bank := _ensure_sound_bank()
	var clean := biome_id.strip_edges().to_lower()
	_current_biome_id = clean
	if clean == "" or _places_sound:
		var r_off := bank.set_ambience(&"", fade_sec, bridge_seed, _active_slot, volume_db)
		return _record_bridge_event(&"biome_ambience", r_off, {"biome_id": clean})
	var cue := resolve_biome_ambience_cue(clean)
	var r := bank.set_ambience(cue, fade_sec, bridge_seed, _active_slot, volume_db)
	return _record_bridge_event(&"biome_ambience", r, {"biome_id": clean, "ambience_cue": cue})


func resolve_biome_ambience_cue(biome_id: String) -> StringName:
	var bank := _ensure_sound_bank()
	var clean := biome_id.strip_edges().to_lower().replace("-", "_").replace(" ", "_")
	if clean == "":
		return &""
	if clean.begins_with("amb_") and bank.has_cue(StringName(clean)):
		return StringName(clean)
	_ensure_biome_index_loaded()
	var family := String(_biome_family_cache.get(clean, ""))
	if family == "":
		family = String(BIOME_FAMILY_ALIASES.get(clean, clean))
	var cover_cue := bank.resolve_cover("biome:" + family, bridge_seed, _active_slot, 0)
	if cover_cue != &"":
		return cover_cue
	var direct := StringName("amb_" + family)
	if bank.has_cue(direct):
		return direct
	var direct_clean := StringName("amb_" + clean)
	if bank.has_cue(direct_clean):
		return direct_clean
	return &"amb_temperate"


static func _ensure_biome_index_loaded() -> void:
	if _biome_index_loaded and _biome_index_country == DataRoot.country_on():
		return
	_biome_index_loaded = true
	_biome_index_country = DataRoot.country_on()
	var parsed: Variant = DataRoot.load_json("biomes/_index.json")
	if parsed is Dictionary and (parsed as Dictionary).get("biomes") is Array:
		for item_v: Variant in ((parsed as Dictionary)["biomes"] as Array):
			if item_v is Dictionary:
				var d := item_v as Dictionary
				var bid := String(d.get("id", "")).strip_edges().to_lower()
				var fam := String(d.get("family", "")).strip_edges().to_lower()
				if bid != "" and fam != "":
					_biome_family_cache[bid] = fam


func current_biome() -> String:
	return _current_biome_id


func current_ambience_cue() -> StringName:
	return sound_bank.current_ambience() if is_instance_valid(sound_bank) else &""


# ==============================================================================
# 7. Per-Slot Caption Bars & ClientPrefsStore Mixer/Accessibility Sync
# ==============================================================================

## Registers a per-slot caption callback (supports 3-arg `(cue, text, bus)`,
## 4-arg `(slot, cue, text, bus)`, or 1-arg `(dict)` callables) strictly isolated to `slot`.
func attach_caption_bar(slot: int, callback: Callable) -> bool:
	if slot < 0 or not callback.is_valid():
		return false
	_ensure_sound_bank()
	_ensure_caption_connection()
	if not _caption_callbacks.has(slot):
		_caption_callbacks[slot] = [] as Array[Callable]
	var list: Array = _caption_callbacks[slot]
	if not (callback in list):
		list.append(callback)
	return true


func detach_caption_bar(slot: int, callback: Callable = Callable()) -> void:
	if not _caption_callbacks.has(slot):
		return
	if not callback.is_valid():
		_caption_callbacks.erase(slot)
	else:
		var list: Array = _caption_callbacks[slot]
		list.erase(callback)
		if list.is_empty():
			_caption_callbacks.erase(slot)


## Binds a CaptionStrip overlay directly to this bridge's SoundBank + ClientPrefsStore.
func attach_caption_strip(strip: CaptionStrip, slot: int = -1) -> bool:
	if not is_instance_valid(strip):
		return false
	var bank := _ensure_sound_bank()
	var target_slot := strip.player_slot if slot < 0 else slot
	strip.bind(bank, target_slot, _prefs)
	if not (strip in _caption_strips):
		_caption_strips.append(strip)
	return true


func detach_caption_strip(strip: CaptionStrip) -> void:
	if is_instance_valid(strip):
		strip.unbind()
	_caption_strips.erase(strip)


func _ensure_caption_connection() -> void:
	if _caption_signal_connected or not is_instance_valid(sound_bank):
		return
	if not sound_bank.caption_emitted.is_connected(_on_sound_bank_caption_emitted):
		sound_bank.caption_emitted.connect(_on_sound_bank_caption_emitted)
	_caption_signal_connected = true


func _on_sound_bank_caption_emitted(slot: int, cue_name: StringName, text: String, bus: StringName) -> void:
	if not _caption_callbacks.has(slot):
		return
	var list: Array = (_caption_callbacks[slot] as Array).duplicate()
	for cb: Callable in list:
		if not cb.is_valid():
			continue
		var argc := cb.get_argument_count()
		if argc == 3:
			cb.call(cue_name, text, bus)
		elif argc == 1:
			cb.call({"slot": slot, "cue_name": cue_name, "text": text, "bus": bus})
		else:
			cb.call(slot, cue_name, text, bus)


## Syncs ClientPrefsStore 5-bus volumes + accessibility caption prefs onto SoundBank and strips.
func sync_prefs(prefs_store: ClientPrefsStore, slot: int = 0) -> Dictionary:
	_prefs = prefs_store
	_active_slot = maxi(0, slot)
	var bank := _ensure_sound_bank()
	var gains := bank.bind_prefs(prefs_store, _active_slot)
	for strip: CaptionStrip in _caption_strips:
		if is_instance_valid(strip):
			strip.sync_prefs(prefs_store)
	_update_submerge_audio_dip()
	return gains


# ==============================================================================
# Deterministic Step (Footsteps, Swim Strokes, Fire Crackle & Crossfades)
# ==============================================================================

## Advances locomotion footsteps, active swim strokes, spreading fire crackles, and ambience crossfades.
## Called automatically in `_physics_process(delta)` when `auto_tick = true`, and callable headlessly.
func tick(delta: float) -> void:
	if delta <= 0.0 or not is_finite(delta):
		return
	_sim_clock += delta
	var bank := _ensure_sound_bank()

	# 1. Attached RigActor footsteps & swim strokes
	var dead_iids: Array[int] = []
	for iid_v: Variant in _actors.keys():
		var iid := int(iid_v)
		var rec: Dictionary = _actors[iid]
		var actor_v: Variant = rec.get("actor", null)
		if not is_instance_valid(actor_v):
			dead_iids.append(iid)
			continue
		var actor := actor_v as RigActor
		if actor.is_down():
			continue
		if actor.is_swimming:
			rec["stroke_n"] = _swim_stroke(actor, int(rec["stroke_n"]))
		elif actor.is_on_floor() and actor.anim != null and not actor.is_riding():      # (in the saddle his legs go with the horse: her hoofs are the steps)
			var hc := int(floor(actor.anim.phase / PI))
			if actor.anim.speed > 0.35:
				if hc != int(rec["last_half_cycle"]):
					rec["last_half_cycle"] = hc
					on_footstep(actor, -1, &"step")
			else:
				rec["last_half_cycle"] = hc
	for iid: int in dead_iids:
		_detach_actor_by_iid(iid)

	# 2. Swimmers attached via attach_swim without attach_actor
	for swim_iid_v: Variant in _swim_actors.keys():
		var swim_iid := int(swim_iid_v)
		var arr: Array = _swim_actors[swim_iid]
		for a_v: Variant in arr:
			if not is_instance_valid(a_v):
				continue
			var a := a_v as RigActor
			if _actors.has(a.get_instance_id()):
				continue
			if a.is_swimming and not a.is_down():
				var a_iid := a.get_instance_id()
				_swim_stroke_n[a_iid] = _swim_stroke(a, int(_swim_stroke_n.get(a_iid, a.stroke_n)))

	# 3. Active MatterWatch fire spread crackles
	for fkey: String in _active_fires.keys():
		var fd: Dictionary = _active_fires[fkey]
		fd["acc"] = float(fd["acc"]) + delta
		if float(fd["acc"]) >= FIRE_SPREAD_INTERVAL_S:
			fd["acc"] = fmod(float(fd["acc"]), FIRE_SPREAD_INTERVAL_S)
			on_fire_event(&"spread", fd["pos"] as Vector3, int(fd["slot"]), String(fd.get("stuff", "")))


# ==============================================================================
# Clean Teardown & Inspection Helpers
# ==============================================================================

## Disconnects ALL attached systems, caption callbacks, strips, and audio effects (0 leaks).
func detach_all() -> void:
	for iid_v: Variant in _actors.keys().duplicate():
		_detach_actor_by_iid(int(iid_v))
	_actors.clear()
	_actor_by_id.clear()

	for rec: Dictionary in _magic_records:
		_disconnect_magic_record(rec)
	_magic_records.clear()

	for rec: Dictionary in _swim_records:
		_disconnect_swim_record(rec)
	_swim_records.clear()
	_swim_actors.clear()
	_swim_stroke_n.clear()
	_swim_head_under.clear()
	_submerged_slots.clear()
	_clear_submerge_filter()

	for rec: Dictionary in _matter_records:
		_disconnect_matter_record(rec)
	_matter_records.clear()
	_active_fires.clear()

	if is_instance_valid(sound_bank):
		for ma: MaterialAudio in _material_audios.duplicate():
			sound_bank.unbridge_material_audio(ma)
		if _caption_signal_connected and sound_bank.caption_emitted.is_connected(_on_sound_bank_caption_emitted):
			sound_bank.caption_emitted.disconnect(_on_sound_bank_caption_emitted)
	_material_audios.clear()
	_caption_callbacks.clear()
	_caption_signal_connected = false

	for strip: CaptionStrip in _caption_strips.duplicate():
		if is_instance_valid(strip):
			strip.unbind()
	_caption_strips.clear()


func event_log() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var n := _event_log.size()
	if _event_log_head == 0 or n < MAX_BRIDGE_LOG:
		for d: Dictionary in _event_log:
			out.append(d.duplicate(false))
	else:
		for i in n:
			out.append(_event_log[(_event_log_head + i) % n].duplicate(false))
	return out


func clear_event_log() -> void:
	_event_log.clear()
	_event_log_head = 0


func attached_counts() -> Dictionary:
	var cap_cb_total := 0
	for k: Variant in _caption_callbacks.keys():
		cap_cb_total += (_caption_callbacks[k] as Array).size()
	return {
		"actors": _actors.size(),
		"magic": _magic_records.size(),
		"swim": _swim_records.size(),
		"matter_watch": _matter_records.size(),
		"material_audio": _material_audios.size(),
		"caption_callbacks": cap_cb_total,
		"caption_strips": _caption_strips.size(),
		"submerge_fx": _submerge_fx.size(),
	}


# ==============================================================================
# Pure Cue Resolution Helpers (Deterministic, Cover-Tag Backed)
# ==============================================================================

static func _norm_token(raw: String, fallback: String) -> String:
	var s := raw.strip_edges().to_lower().replace(" ", "_").replace("-", "_")
	return s if s != "" else fallback


func weapon_swing_cue(family: StringName) -> StringName:
	var key := String(family).strip_edges().to_lower()
	if WEAPON_SWING_CUES.has(key):
		return WEAPON_SWING_CUES[key]
	var bank := _ensure_sound_bank()
	var cov := bank.resolve_cover("weapon:%s:swing" % key, bridge_seed, _active_slot, 0)
	if cov != &"":
		return cov
	return &"wpn_swing_blade"


func weapon_parry_cue(family: StringName) -> StringName:
	var key := String(family).strip_edges().to_lower()
	if key == "" or key == "fist":
		key = "unarmed"
	var bank := _ensure_sound_bank()
	var cov := bank.resolve_cover("weapon:%s:parry" % key, bridge_seed, _active_slot, 0)
	return cov if cov != &"" else &"combat_parry"


func _block_cue_for_actor(actor: RigActor, rec: Dictionary) -> StringName:
	var smat := String(rec.get("shield_material", "")).strip_edges().to_lower()
	if smat == "" and actor.has_meta(&"shield_material"):
		smat = String(actor.get_meta(&"shield_material")).strip_edges().to_lower()
	if smat in ["gear.timber", "timber", "wood", "oak"]:
		return &"impact_wood"
	var fam := String(_resolve_actor_weapon_family(actor)).strip_edges().to_lower()
	if fam in ["", "fist", "unarmed", "ranged", "thrown"]:
		return &"impact_wood"
	return &"clang_metal"


func armour_hit_cue(armour_material: String) -> StringName:
	var key := armour_material.strip_edges().to_lower()
	if ARMOUR_HIT_CUES.has(key):
		return ARMOUR_HIT_CUES[key]
	var bank := _ensure_sound_bank()
	var cov := bank.resolve_cover("armour:" + key, bridge_seed, _active_slot, 0)
	if cov != &"":
		return cov
	return &"hit_flesh"


static func normalize_spell_school(school: String) -> String:
	var key := school.strip_edges().to_lower().replace(" ", "_").replace("-", "_")
	if SPELL_SCHOOL_ALIASES.has(key):
		return String(SPELL_SCHOOL_ALIASES[key])
	return "heat"


func spell_cue(school: String, phase: String = "cast") -> StringName:
	var norm_s := normalize_spell_school(school)
	var norm_p := "impact" if phase.strip_edges().to_lower() == "impact" else "cast"
	var bank := _ensure_sound_bank()
	var cov := bank.resolve_cover("spell:%s:%s" % [norm_s, norm_p], bridge_seed, _active_slot, 0)
	if cov != &"":
		return cov
	return StringName("spell_%s_%s" % [norm_s, norm_p])


func body_cue(body_type: String, phase: String = "hurt") -> StringName:
	var key := _norm_token(body_type, "humanoid")
	var is_death := phase.strip_edges().to_lower() == "death"
	if BODY_VOICE_CUES.has(key):
		var pair: Array = BODY_VOICE_CUES[key]
		return pair[1] if is_death else pair[0]
	var bank := _ensure_sound_bank()
	var cov := bank.resolve_cover("body:%s:%s" % [key, "death" if is_death else "hurt"], bridge_seed, _active_slot, 0)
	if cov != &"":
		return cov
	return &"actor_humanoid_death" if is_death else &"actor_humanoid_hurt"


func ui_foley_cue(action: StringName) -> StringName:
	var key := StringName(_norm_token(String(action), "click"))
	if UI_FOLEY_CUES.has(key):
		return UI_FOLEY_CUES[key]
	var bank := _ensure_sound_bank()
	var cov := bank.resolve_cover("ui:" + String(key), bridge_seed, _active_slot, 0)
	if cov != &"":
		return cov
	if bank.has_cue(key):
		return bank.resolve_cue_name(key, bridge_seed, _active_slot, 0)
	return &"ui_click"


static func _surface_cue(surface: int, action: StringName) -> StringName:
	var row: Dictionary = MaterialAudio.SURFACE_SFX.get(surface, MaterialAudio.SURFACE_SFX[VoxelPalette.Surface.STONE])
	return row.get(action, &"step_stone")
