class_name FullNeedsDiseaseSim
extends RefCounted
## M11 `player.needs = full` & Personal Disease Simulation (GAME_PLAN §6 M11, GAPS G-5 & G-11).
## Runs cleanly alongside canonical `NeedsSim` (`off` / `wet_cold` / `full`):
##   - `off`: zero drain across wet/cold, hunger, thirst, fatigue, cleanliness; cooked-food buffs still apply.
##   - `wet_cold`: delegates wet/cold to canonical `NeedsSim`; hunger/thirst/fatigue/cleanliness hold steady.
##   - `full`: adds hunger, thirst, fatigue/sleep debt, warmth (synced with `NeedsSim`), cleanliness, plus
##     environmental & contagious diseases (swamp_ague, chill_fever, wound_rot, camp_pox), incubation,
##     symptoms, remedies/apothecary cures, and `NoticeFeed` warnings.
##
## Strictly multiplayer-ready (MULTIPLAYER_READY.md): zero player singletons!

signal warning_emitted(player_slot: int, kind: StringName, text: String)
signal disease_changed(player_slot: int, disease_id: String, stage: String)

const SCHEMA_VERSION := 1
const MODE_OFF := &"off"
const MODE_WET_COLD := &"wet_cold"
const MODE_FULL := &"full"

const DISEASES := {
	"swamp_ague": {
		"name": "Swamp Ague",
		"contagious": false,
		"incubation_hours": 12.0,
		"acute_hours": 36.0,
		"stamina_penalty": 0.20,
		"will_penalty": 0.10,
		"fatigue_rate_mult": 1.25,
		"remedies": ["willow_bark_tonic", "apothecary_purge", "temple_blessing"],
		"symptom_text": "Shaking chills and marsh-sweat set in (Swamp Ague).",
	},
	"chill_fever": {
		"name": "Chill Fever",
		"contagious": false,
		"incubation_hours": 8.0,
		"acute_hours": 30.0,
		"stamina_penalty": 0.18,
		"will_penalty": 0.12,
		"fatigue_rate_mult": 1.35,
		"remedies": ["hearth_broth_tincture", "apothecary_purge", "temple_blessing"],
		"symptom_text": "Deep marrow-chill and dry cough take hold (Chill Fever).",
	},
	"wound_rot": {
		"name": "Wound Rot",
		"contagious": false,
		"incubation_hours": 16.0,
		"acute_hours": 40.0,
		"stamina_penalty": 0.25,
		"will_penalty": 0.08,
		"fatigue_rate_mult": 1.20,
		"remedies": ["yarrow_poultice", "apothecary_purge", "temple_blessing"],
		"symptom_text": "An untreated cut swells hot and angry (Wound Rot).",
	},
	"camp_pox": {
		"name": "Camp Pox",
		"contagious": true,
		"contagion_radius_m": 4.5,
		"contagion_base_prob": 0.55,
		"incubation_hours": 18.0,
		"acute_hours": 48.0,
		"stamina_penalty": 0.22,
		"will_penalty": 0.20,
		"fatigue_rate_mult": 1.30,
		"remedies": ["silverleaf_draught", "apothecary_purge", "temple_blessing"],
		"symptom_text": "Red fever-spots bloom across the wrists (Camp Pox — contagious!).",
	},
}

const REMEDIES := {
	"willow_bark_tonic": {"name": "Willow-Bark Tonic", "cures": ["swamp_ague"], "immunity_hours": 48.0},
	"hearth_broth_tincture": {"name": "Hearth-Broth Tincture", "cures": ["chill_fever"], "immunity_hours": 48.0},
	"yarrow_poultice": {"name": "Yarrow Poultice", "cures": ["wound_rot"], "immunity_hours": 48.0},
	"silverleaf_draught": {"name": "Silverleaf Draught", "cures": ["camp_pox"], "immunity_hours": 72.0},
	"apothecary_purge": {"name": "Apothecary Broad Purge", "cures": ["swamp_ague", "chill_fever", "wound_rot", "camp_pox"], "immunity_hours": 72.0},
	"temple_blessing": {"name": "Sanctity Shrine Blessing", "cures": ["swamp_ague", "chill_fever", "wound_rot", "camp_pox"], "immunity_hours": 96.0},
}

var world_seed: int = 1
var mode: StringName = MODE_FULL
var disease_virulence: float = 1.0
var systems_plague_enabled: bool = true
var rng_salt_plr: int = 0
var needs_sim: NeedsSim
var notice_feed: NoticeFeed = null
var _slots: Dictionary = {}   # valid player_slot (0..254) -> Dictionary


func _init(p_mode: StringName = MODE_FULL, p_seed: int = 1, p_needs_sim: NeedsSim = null, p_notice_feed: NoticeFeed = null) -> void:
	world_seed = p_seed
	needs_sim = p_needs_sim if p_needs_sim != null else NeedsSim.new(NeedsSim.MODE_WET_COLD)
	notice_feed = p_notice_feed
	set_mode(p_mode)


func apply_knobs(overrides: Dictionary) -> void:
	if overrides.is_empty():
		return
	if overrides.has("people.disease_virulence"):
		disease_virulence = clampf(_finite_float(overrides["people.disease_virulence"], 1.0), 0.0, 3.0)
	if overrides.has("systems.plague"):
		systems_plague_enabled = bool(overrides["systems.plague"])
	if overrides.has("rng.salt.plr"):
		rng_salt_plr = RealmRng.sanitize_salt(overrides["rng.salt.plr"])


static func is_valid_slot(player_slot: int) -> bool:
	return player_slot >= 0 and player_slot < SaveGame.SHARED_SECTION


static func _finite_float(v: Variant, fallback: float) -> float:
	if (v is bool) or not (v is float or v is int):
		return fallback
	var fv := float(v)
	return fv if is_finite(fv) else fallback


func set_mode(p_mode: StringName) -> void:
	if p_mode == MODE_OFF:
		mode = MODE_OFF
		needs_sim.set_mode(NeedsSim.MODE_OFF)
		for s: int in _slots.keys():
			_zero_needs_only(_slots[s])
	elif p_mode == MODE_WET_COLD:
		mode = MODE_WET_COLD
		needs_sim.set_mode(NeedsSim.MODE_WET_COLD)
	else:
		mode = MODE_FULL
		needs_sim.set_mode(NeedsSim.MODE_WET_COLD)


func _new_slot_state(player_slot: int) -> Dictionary:
	return {
		"player_slot": player_slot,
		"hunger": 0.0,              # 0=full, 100=famished
		"thirst": 0.0,              # 0=hydrated, 100=parched
		"fatigue": 0.0,             # 0=rested, 100=48h sleep debt
		"warmth": 100.0,            # 100=warm (37C), 0=freezing (synced with NeedsSim.cold)
		"cleanliness": 100.0,       # 100=clean, 0=filthy
		"wetness": 0.0,
		"cold": 0.0,
		"stamina_regen_mult": 1.0,
		"will_regen_mult": 1.0,
		"vision_blur": 0.0,
		"exhausted_downed": false,
		"cooked_buffs": [],         # Array[Dictionary]
		"diseases": {},             # disease_id -> {stage, hours_elapsed, severity, contracted_tick}
		"immunities": {},           # disease_id -> remaining_hours (float)
		"warnings": [],             # Array[Dictionary]
		"warning_flags": {},        # prevent duplicate spam per threshold
		"chill_h": 0.0,             # cloud WE: hours wet and chilled through (_chill)
	}


func _zero_needs_only(st: Dictionary) -> void:
	st["hunger"] = 0.0
	st["thirst"] = 0.0
	st["fatigue"] = 0.0
	st["warmth"] = 100.0
	st["cleanliness"] = 100.0
	st["wetness"] = 0.0
	st["cold"] = 0.0
	st["stamina_regen_mult"] = 1.0
	st["will_regen_mult"] = 1.0
	st["vision_blur"] = 0.0
	st["exhausted_downed"] = false


func register_slot(player_slot: int) -> bool:
	if not is_valid_slot(player_slot):
		return false
	needs_sim.register_slot(player_slot)
	if not _slots.has(player_slot):
		_slots[player_slot] = _new_slot_state(player_slot)
	return true


func unregister_slot(player_slot: int) -> void:
	needs_sim.unregister_slot(player_slot)
	_slots.erase(player_slot)


func has_slot(player_slot: int) -> bool:
	return is_valid_slot(player_slot) and _slots.has(player_slot)


func slot_ids() -> Array[int]:
	var out: Array[int] = []
	for k in _slots.keys():
		out.append(int(k))
	out.sort()
	return out


func ensure_slot(player_slot: int) -> Dictionary:
	if not is_valid_slot(player_slot):
		return {}
	needs_sim.ensure_slot(player_slot)
	if not _slots.has(player_slot):
		_slots[player_slot] = _new_slot_state(player_slot)
	return _slots[player_slot]


func state_of(player_slot: int) -> Dictionary:
	if not is_valid_slot(player_slot):
		return {}
	if _slots.has(player_slot):
		return (_slots[player_slot] as Dictionary).duplicate(true)
	return _new_slot_state(player_slot)


## Fixed-step update in game-hours (`hours_dt`) alongside canonical `NeedsSim` (using `wet_cold_dt_sec`).
## `env`: {in_water, submersion, rain, ambient_temp_c, near_hearth, hearth_strength, wind_chill,
##         insulation, exertion, dirty_work, biome_id, wound_untreated, tick, settlement_id}
func tick_hours(player_slot: int, hours_dt: float, env: Dictionary = {}) -> Dictionary:
	if not is_valid_slot(player_slot):
		return {}
	var st := ensure_slot(player_slot)
	var hdt := maxf(0.0, _finite_float(hours_dt, 0.0))
	var tick := int(env.get("tick", 0))
	var sid := int(env.get("settlement_id", 1))

	# Cooked buffs tick in ALL modes (GAPS G-5: cooked food buffs apply even when needs = off).
	var buff_stamina := 0.0
	var buff_warmth := 0.0
	var next_buffs: Array = []
	for b_v in (st["cooked_buffs"] as Array):
		var b: Dictionary = b_v
		var rem := float(b.get("remaining_hours", 0.0)) - hdt
		if rem > 0.0:
			b["remaining_hours"] = rem
			buff_stamina += float(b.get("stamina_bonus", 0.0))
			buff_warmth += float(b.get("warmth_bonus", 0.0))
			next_buffs.append(b)
	st["cooked_buffs"] = next_buffs

	if mode == MODE_OFF:
		needs_sim.tick_slot(player_slot, hdt * 2.0, env)
		_zero_needs_only(st)
		st["stamina_regen_mult"] = clampf(1.0 + buff_stamina, 0.45, 1.50)
		return st

	# Step canonical NeedsSim for wetness & cold.
	var ns_env := env.duplicate(true)
	if buff_warmth > 0.0:
		ns_env["insulation"] = clampf(_finite_float(env.get("insulation", 0.15), 0.15) + buff_warmth * 0.25, 0.0, 0.70)
	var wc_sec := _finite_float(env.get("wet_cold_dt_sec", hdt * 1.5), hdt * 1.5)
	var ns := needs_sim.tick_slot(player_slot, wc_sec, ns_env)
	st["wetness"] = float(ns["wetness"])
	st["cold"] = float(ns["cold"])
	st["warmth"] = clampf(100.0 - float(ns["cold"]), 0.0, 100.0)

	if mode == MODE_WET_COLD:
		st["stamina_regen_mult"] = clampf(float(ns["stamina_regen_mult"]) + buff_stamina, 0.45, 1.50)
		st["will_regen_mult"] = 1.0
		st["vision_blur"] = 0.0
		st["exhausted_downed"] = bool(ns["hypothermia_downed"])
		return st

	# MODE_FULL: hunger, thirst, fatigue/sleep debt, cleanliness, and diseases.
	var exertion := clampf(_finite_float(env.get("exertion", 1.0), 1.0), 0.3, 2.5)
	var amb_c := _finite_float(env.get("ambient_temp_c", 15.0), 15.0)
	var dirty_work := clampf(_finite_float(env.get("dirty_work", 0.0), 0.0), 0.0, 2.0)

	# Decay temporary immunities
	var imm: Dictionary = st["immunities"]
	var imm_keys := imm.keys()
	for ik in imm_keys:
		var rem_i := float(imm[ik]) - hdt
		if rem_i <= 0.0:
			imm.erase(ik)
		else:
			imm[ik] = rem_i

	# Disease fatigue rate multiplier
	var dis_fatigue_mult := 1.0
	var dis_stam_pen := 0.0
	var dis_will_pen := 0.0
	var diseases: Dictionary = st["diseases"]
	var dkeys := diseases.keys()
	dkeys.sort()
	for dk in dkeys:
		var did := String(dk)
		var drec: Dictionary = diseases[did]
		var ddef: Dictionary = DISEASES[did]
		drec["hours_elapsed"] = float(drec["hours_elapsed"]) + hdt
		var prev_stage := String(drec["stage"])
		var elapsed := float(drec["hours_elapsed"])
		var inc_h := float(ddef["incubation_hours"])
		var acute_h := float(ddef["acute_hours"])
		var new_stage := prev_stage
		if prev_stage != "recovering":
			if elapsed >= acute_h:
				new_stage = "acute"
				drec["severity"] = 1.0
			elif elapsed >= inc_h:
				new_stage = "symptomatic"
				drec["severity"] = clampf(0.45 + 0.55 * ((elapsed - inc_h) / maxf(1.0, acute_h - inc_h)), 0.45, 1.0)
			else:
				new_stage = "incubating"
				drec["severity"] = 0.0
		drec["stage"] = new_stage
		if new_stage != prev_stage:
			disease_changed.emit(player_slot, did, new_stage)
			if new_stage == "symptomatic" or new_stage == "acute":
				_emit_warning(player_slot, &"disease", String(ddef["symptom_text"]), tick, sid, "event.FeastSickness")
		if new_stage == "symptomatic" or new_stage == "acute":
			var sev := float(drec["severity"])
			dis_stam_pen += float(ddef["stamina_penalty"]) * sev
			dis_will_pen += float(ddef["will_penalty"]) * sev
			dis_fatigue_mult = maxf(dis_fatigue_mult, 1.0 + (float(ddef["fatigue_rate_mult"]) - 1.0) * sev)

	# Need accumulation (1 full meal per 24h keeps hunger well-managed; 48h awake -> fatigue 100)
	var heat_thirst := 1.0 + maxf(0.0, amb_c - 20.0) * 0.04
	st["hunger"] = clampf(float(st["hunger"]) + 2.6 * exertion * hdt, 0.0, 100.0)
	st["thirst"] = clampf(float(st["thirst"]) + 3.4 * exertion * heat_thirst * hdt, 0.0, 100.0)
	st["fatigue"] = clampf(float(st["fatigue"]) + (100.0 / 48.0) * dis_fatigue_mult * hdt, 0.0, 100.0)
	var clean_loss := (0.65 + dirty_work * 3.8 + (1.5 if String(env.get("biome_id", "")) == "fen" else 0.0)) * hdt
	st["cleanliness"] = clampf(float(st["cleanliness"]) - clean_loss, 0.0, 100.0)

	# Environmental disease checks (deterministic via STREAM_PLR_DISEASE)
	var biome_id := String(env.get("biome_id", "temperate_meadow"))
	var filth_factor := clampf((60.0 - float(st["cleanliness"])) / 60.0, 0.0, 1.0)
	if (biome_id == "fen" or biome_id == "salt_marsh" or biome_id == "mangrove") and (float(st["wetness"]) > 30.0 or filth_factor > 0.25):
		expose_slot(player_slot, "swamp_ague", clampf(0.18 + filth_factor * 0.28, 0.0, 0.75) * minf(1.0, hdt / 6.0), tick, sid)
	if env.has("chill"):
		_chill(player_slot, st, hdt, env, tick, sid)
	elif float(st["cold"]) >= 55.0 and float(st["wetness"]) >= 35.0:
		expose_slot(player_slot, "chill_fever", clampf(0.22 + (float(st["cold"]) - 55.0) * 0.01, 0.0, 0.80) * minf(1.0, hdt / 6.0), tick, sid)
	if bool(env.get("wound_untreated", false)):
		expose_slot(player_slot, "wound_rot", clampf(0.20 + filth_factor * 0.40, 0.0, 0.85) * minf(1.0, hdt / 6.0), tick, sid)

	# Derived physiology penalties (GAPS G-5: missing meals -25% stamina; 48h fatigue blurs vision & slows Will)
	var hunger_pen := 0.25 if float(st["hunger"]) >= 65.0 else (0.10 if float(st["hunger"]) >= 45.0 else 0.0)
	var thirst_pen := 0.20 if float(st["thirst"]) >= 70.0 else 0.0
	var fatigue_will_pen := 0.30 if float(st["fatigue"]) >= 75.0 else (0.12 if float(st["fatigue"]) >= 50.0 else 0.0)

	st["stamina_regen_mult"] = clampf(float(ns["stamina_regen_mult"]) - hunger_pen - thirst_pen - dis_stam_pen + buff_stamina, 0.25, 1.50)
	st["will_regen_mult"] = clampf(1.0 - fatigue_will_pen - dis_will_pen, 0.25, 1.25)
	st["vision_blur"] = clampf((float(st["fatigue"]) - 70.0) / 30.0, 0.0, 1.0)
	st["exhausted_downed"] = bool(ns["hypothermia_downed"]) or float(st["hunger"]) >= 99.5 or float(st["thirst"]) >= 99.5 or float(st["fatigue"]) >= 99.5

	# Surface warnings once per threshold crossing
	var wflags: Dictionary = st["warning_flags"]
	if float(st["hunger"]) >= 70.0 and not bool(wflags.get("hungry", false)):
		wflags["hungry"] = true
		_emit_warning(player_slot, &"hunger", "Your stomach gnaws with hunger — stamina recovery slows.", tick, sid, "event.FeastSickness")
	elif float(st["hunger"]) < 40.0:
		wflags["hungry"] = false

	if float(st["fatigue"]) >= 75.0 and not bool(wflags.get("fatigued", false)):
		wflags["fatigued"] = true
		_emit_warning(player_slot, &"fatigue", "Heavy sleep debt blurs your sight — find a bed or camp.", tick, sid, "event.FeastSickness")
	elif float(st["fatigue"]) < 40.0:
		wflags["fatigued"] = false

	return st


## Cloud WE: the winter fever as the walked country has it (env.chill: how the wet, the air and the wind chill him through
## his clothes, 0..100, NeedsSim.chill01; ValleySickness.chill_env). Never sudden: chilled through for an hour he is told
## so, and only hours after that, still out in it, can it turn to a fever; dry and warm it leaves him twice as fast.
const CHILL_FROM := 40.0
const CHILL_TOLD_H := 1.0
const CHILL_FEVER_H := 4.0
const CHILL_MOST_H := 12.0


func _chill(player_slot: int, st: Dictionary, hdt: float, env: Dictionary, tick: int, sid: int) -> void:
	var level := _finite_float(env.get("chill", 0.0), 0.0)
	var out_h := minf(hdt, _finite_float(env.get("chill_hours", hdt), hdt))      # of one leap of the clock, so long in the open
	if env.has("chill_hours"):
		env["chill_hours"] = maxf(0.0, float(env["chill_hours"]) - out_h)
	var flags: Dictionary = st["warning_flags"]
	var was := float(st.get("chill_h", 0.0))
	if level < CHILL_FROM or out_h <= 0.0:
		st["chill_h"] = maxf(0.0, was - 2.0 * hdt)
		if float(st["chill_h"]) <= 0.0:
			flags.erase("chilled")
		return
	st["chill_h"] = minf(CHILL_MOST_H, was + out_h)
	if float(st["chill_h"]) >= CHILL_TOLD_H and not bool(flags.get("chilled", false)):
		flags["chilled"] = true
		_emit_warning(player_slot, &"chill", "You are wet and chilled through. Get dry and warm, or a fever may come of it.", tick, sid, "event.FeastSickness")
		return      # told now: never in the same breath
	if was >= CHILL_FEVER_H:
		expose_slot(player_slot, "chill_fever", clampf(0.22 + (level - CHILL_FROM) * 0.01, 0.0, 0.60) * minf(1.0, out_h / 6.0), tick, sid)


## Attempts deterministic disease exposure via canonical `RealmRng.STREAM_PLR_DISEASE`.
func expose_slot(player_slot: int, disease_id: String, probability: float, tick: int = 0, settlement_id: int = 1) -> Dictionary:
	if not systems_plague_enabled:
		return {"ok": true, "contracted": false, "infected": false, "reason": "plague_disabled"}
	if not is_valid_slot(player_slot):
		return {"ok": false, "contracted": false, "error": "invalid_slot"}
	if not DISEASES.has(disease_id):
		return {"ok": false, "contracted": false, "error": "unknown_disease"}
	var st := ensure_slot(player_slot)
	var diseases: Dictionary = st["diseases"]
	if diseases.has(disease_id):
		return {"ok": true, "contracted": false, "reason": "already_infected"}
	if (st["immunities"] as Dictionary).has(disease_id):
		return {"ok": true, "contracted": false, "reason": "immune"}
	var base_p := clampf(_finite_float(probability, 0.0), 0.0, 1.0)
	var p := clampf(base_p * disease_virulence, 0.0, 1.0)
	if p <= 0.0:
		return {"ok": true, "contracted": false, "reason": "resisted"}
	var eid := RealmRng.hash_string("dis:%d:%s" % [player_slot, disease_id])
	var plr_seed := RealmRng.salt_seed(world_seed, rng_salt_plr)
	var hit := RealmRng.draw_chance(plr_seed, eid, RealmRng.STREAM_PLR_DISEASE, tick, 0, p)
	if not hit:
		return {"ok": true, "contracted": false, "reason": "resisted"}
	diseases[disease_id] = {
		"disease_id": disease_id,
		"stage": "incubating",
		"hours_elapsed": 0.0,
		"severity": 0.0,
		"contracted_tick": tick,
	}
	disease_changed.emit(player_slot, disease_id, "incubating")
	return {"ok": true, "contracted": true, "disease_id": disease_id, "stage": "incubating"}


## Contagion check from an infected `from_slot` to `to_slot` at `distance_m`.
func check_contagion(from_slot: int, to_slot: int, distance_m: float, tick: int = 0, settlement_id: int = 1) -> Dictionary:
	if not systems_plague_enabled:
		return {"ok": true, "infected": false, "transmitted": [] as Array[String], "reason": "plague_disabled"}
	if not is_valid_slot(from_slot) or not is_valid_slot(to_slot) or from_slot == to_slot:
		return {"ok": false, "transmitted": []}
	var src := ensure_slot(from_slot)
	var dst := ensure_slot(to_slot)
	var dist := maxf(0.0, _finite_float(distance_m, 999.0))
	var transmitted: Array[String] = []
	var src_dis: Dictionary = src["diseases"]
	var keys := src_dis.keys()
	keys.sort()
	for dk in keys:
		var did := String(dk)
		var drec: Dictionary = src_dis[did]
		var ddef: Dictionary = DISEASES[did]
		if not bool(ddef.get("contagious", false)):
			continue
		var stg := String(drec["stage"])
		if stg != "symptomatic" and stg != "acute":
			continue
		var rad := float(ddef.get("contagion_radius_m", 4.0))
		if dist > rad:
			continue
		var filth_boost := 1.0 + clampf((100.0 - float(dst["cleanliness"])) / 200.0, 0.0, 0.5)
		var prob := clampf(float(ddef.get("contagion_base_prob", 0.5)) * (1.0 - dist / (rad + 0.5)) * filth_boost, 0.0, 0.95)
		var res := expose_slot(to_slot, did, prob, tick + from_slot * 17, settlement_id)
		if bool(res.get("contracted", false)):
			transmitted.append(did)
			_emit_warning(to_slot, &"contagion", "Close contact exposed you to %s." % String(ddef["name"]), tick, settlement_id, "event.FeastSickness")
	return {"ok": true, "transmitted": transmitted}


func apply_remedy(player_slot: int, remedy_id: String, target_disease: String = "", tick: int = 0, settlement_id: int = 1) -> Dictionary:
	if not is_valid_slot(player_slot):
		return {"ok": false, "error": "invalid_slot"}
	if not REMEDIES.has(remedy_id):
		return {"ok": false, "error": "unknown_remedy"}
	var st := ensure_slot(player_slot)
	var rdef: Dictionary = REMEDIES[remedy_id]
	var cures: Array = rdef["cures"]
	var diseases: Dictionary = st["diseases"]
	var cured: Array[String] = []

	if target_disease != "":
		if not diseases.has(target_disease):
			return {"ok": false, "error": "disease_not_present"}
		if not (target_disease in cures):
			return {"ok": false, "error": "remedy_ineffective"}
		diseases.erase(target_disease)
		(st["immunities"] as Dictionary)[target_disease] = float(rdef["immunity_hours"])
		cured.append(target_disease)
	else:
		var keys := diseases.keys()
		keys.sort()
		for dk in keys:
			var did := String(dk)
			if did in cures:
				diseases.erase(did)
				(st["immunities"] as Dictionary)[did] = float(rdef["immunity_hours"])
				cured.append(did)
		if cured.is_empty():
			return {"ok": false, "error": "no_matching_disease"}

	for did: String in cured:
		disease_changed.emit(player_slot, did, "cured")
		_emit_warning(player_slot, &"cured", "%s cleared %s." % [String(rdef["name"]), String(DISEASES[did]["name"])], tick, settlement_id, "deed.Heal")
	return {"ok": true, "remedy_id": remedy_id, "cured": cured}


func eat_meal(player_slot: int, nutrition: float, spoiled: bool = false, cooked_buff: Dictionary = {}, tick: int = 0, settlement_id: int = 1) -> Dictionary:
	if not is_valid_slot(player_slot):
		return {"ok": false, "error": "invalid_slot"}
	var st := ensure_slot(player_slot)
	var nut := clampf(_finite_float(nutrition, 35.0), 0.0, 100.0)
	if mode == MODE_FULL:
		st["hunger"] = clampf(float(st["hunger"]) - nut, 0.0, 100.0)
	if not cooked_buff.is_empty():
		var buff := {
			"id": String(cooked_buff.get("id", "hearty_stew")),
			"label": String(cooked_buff.get("label", "Hearty Meal")),
			"stamina_bonus": clampf(_finite_float(cooked_buff.get("stamina_bonus", 0.12), 0.12), -0.5, 0.45),   # cloud W: a spoilt dish slows him
			"warmth_bonus": clampf(_finite_float(cooked_buff.get("warmth_bonus", 0.15), 0.15), 0.0, 0.50),
			"remaining_hours": clampf(_finite_float(cooked_buff.get("remaining_hours", 6.0), 6.0), 0.5, 48.0),
		}
		# Cloud W (CRAFTING section 9: one meal at a time): a meal that names its place takes it from the one before.
		if String(cooked_buff.get("slot", "")) != "":
			buff["slot"] = String(cooked_buff["slot"])
			st["cooked_buffs"] = (st["cooked_buffs"] as Array).filter(func(b: Dictionary) -> bool: return String(b.get("slot", buff["slot"])) != String(buff["slot"]))
		(st["cooked_buffs"] as Array).append(buff)
	var sick := false
	if spoiled and mode == MODE_FULL:
		var ex := expose_slot(player_slot, "swamp_ague", 0.85, tick + 7, settlement_id)
		sick = bool(ex.get("contracted", false))
	return {"ok": true, "hunger": float(st["hunger"]), "cooked_buffs": (st["cooked_buffs"] as Array).size(), "food_sickness": sick}


## Cloud W: what the meals eaten do together now: {stamina, warmth, rows}. At every needs setting.
func meal_bonus(player_slot: int) -> Dictionary:
	var out := {"stamina": 0.0, "warmth": 0.0, "rows": []}
	if not has_slot(player_slot):
		return out
	for b: Dictionary in _slots[player_slot]["cooked_buffs"]:
		out["stamina"] += float(b.get("stamina_bonus", 0.0))
		out["warmth"] += float(b.get("warmth_bonus", 0.0))
		(out["rows"] as Array).append(b)
	return out


## Cloud W: runs the meals' hours down and nothing else (a journey whose needs do not drain: off, wet_cold).
func tick_meals(player_slot: int, hours_dt: float) -> void:
	if not has_slot(player_slot) or hours_dt <= 0.0:
		return
	var left: Array = []
	for b: Dictionary in _slots[player_slot]["cooked_buffs"]:
		b["remaining_hours"] = float(b.get("remaining_hours", 0.0)) - hours_dt
		if float(b["remaining_hours"]) > 0.0:
			left.append(b)
	_slots[player_slot]["cooked_buffs"] = left


func drink_water(player_slot: int, hydration: float, clean: bool = true, tick: int = 0, settlement_id: int = 1) -> Dictionary:
	if not is_valid_slot(player_slot):
		return {"ok": false, "error": "invalid_slot"}
	var st := ensure_slot(player_slot)
	var hyd := clampf(_finite_float(hydration, 45.0), 0.0, 100.0)
	if mode == MODE_FULL:
		st["thirst"] = clampf(float(st["thirst"]) - hyd, 0.0, 100.0)
	var sick := false
	if not clean and mode == MODE_FULL:
		var ex := expose_slot(player_slot, "swamp_ague", 0.65, tick + 13, settlement_id)
		sick = bool(ex.get("contracted", false))
	return {"ok": true, "thirst": float(st["thirst"]), "water_sickness": sick}


func sleep_rest(player_slot: int, hours: float, bed_quality: float = 1.0, near_hearth: bool = true) -> Dictionary:
	if not is_valid_slot(player_slot):
		return {"ok": false, "error": "invalid_slot"}
	var st := ensure_slot(player_slot)
	var hrs := clampf(_finite_float(hours, 8.0), 0.0, 24.0)
	var q := clampf(_finite_float(bed_quality, 1.0), 0.5, 1.8)
	if near_hearth:
		needs_sim.warm_and_dry(player_slot)
		st["wetness"] = 0.0
		st["cold"] = 0.0
		st["warmth"] = 100.0
	if mode == MODE_FULL:
		st["fatigue"] = clampf(float(st["fatigue"]) - hrs * 12.5 * q, 0.0, 100.0)
		st["vision_blur"] = clampf((float(st["fatigue"]) - 70.0) / 30.0, 0.0, 1.0)
		st["exhausted_downed"] = false
	return {"ok": true, "fatigue": float(st["fatigue"]), "warmth": float(st["warmth"])}


func wash_clean(player_slot: int, amount: float = 65.0) -> Dictionary:
	if not is_valid_slot(player_slot):
		return {"ok": false, "error": "invalid_slot"}
	var st := ensure_slot(player_slot)
	st["cleanliness"] = clampf(float(st["cleanliness"]) + clampf(_finite_float(amount, 65.0), 0.0, 100.0), 0.0, 100.0)
	return {"ok": true, "cleanliness": float(st["cleanliness"])}


func _emit_warning(player_slot: int, kind: StringName, text: String, tick: int, settlement_id: int, feed_key: String) -> void:
	var st := ensure_slot(player_slot)
	var warns: Array = st["warnings"]
	warns.append({"kind": String(kind), "text": text, "tick": tick})
	if warns.size() > 32:
		warns.pop_front()
	warning_emitted.emit(player_slot, kind, text)
	if notice_feed != null and notice_feed.has_slot(player_slot):
		var ctx := {"tick": tick, "settlement_id": settlement_id, "text": text, "is_actor": true, "in_settlement": true, "now_ms": tick * 4000}
		if feed_key.begins_with("deed."):
			notice_feed.push_deed(player_slot, feed_key, ctx)
		else:
			notice_feed.push_event(player_slot, feed_key, ctx)


# ==============================================================================
# Lossless Per-Slot Serialization & Deterministic Digest
# ==============================================================================

func to_dict(player_slot: int) -> Dictionary:
	if not is_valid_slot(player_slot):
		return {}
	var st: Dictionary = _slots[player_slot] if _slots.has(player_slot) else _new_slot_state(player_slot)
	var out := {
		"schema_version": SCHEMA_VERSION,
		"mode": String(mode),
		"needs_sim": needs_sim.to_dict(player_slot),
		"hunger": float(st["hunger"]),
		"thirst": float(st["thirst"]),
		"fatigue": float(st["fatigue"]),
		"warmth": float(st["warmth"]),
		"cleanliness": float(st["cleanliness"]),
		"wetness": float(st["wetness"]),
		"cold": float(st["cold"]),
		"stamina_regen_mult": float(st["stamina_regen_mult"]),
		"will_regen_mult": float(st["will_regen_mult"]),
		"vision_blur": float(st["vision_blur"]),
		"exhausted_downed": bool(st["exhausted_downed"]),
		"cooked_buffs": (st["cooked_buffs"] as Array).duplicate(true),
		"diseases": (st["diseases"] as Dictionary).duplicate(true),
		"immunities": (st["immunities"] as Dictionary).duplicate(true),
		"warnings": (st["warnings"] as Array).duplicate(true),
		"warning_flags": (st["warning_flags"] as Dictionary).duplicate(true),
	}
	if float(st.get("chill_h", 0.0)) > 0.0:      # cloud WE, optional: hours wet and chilled through
		out["chill_h"] = float(st["chill_h"])
	return out


func from_dict(player_slot: int, d: Variant) -> Dictionary:
	if not is_valid_slot(player_slot):
		return {"ok": false, "error": "invalid player_slot %d" % player_slot}
	if not (d is Dictionary):
		return {"ok": false, "error": "full_needs snapshot must be a Dictionary"}
	var snap: Dictionary = d
	var ver_v: Variant = snap.get("schema_version", null)
	if (ver_v is bool) or not (ver_v is int) or int(ver_v) != SCHEMA_VERSION:
		return {"ok": false, "error": "unsupported full_needs schema_version %s" % str(ver_v)}

	var ms := String(snap.get("mode", "full"))
	if ms != "off" and ms != "wet_cold" and ms != "full":
		return {"ok": false, "error": "invalid full_needs mode '%s'" % ms}

	# Validate nested NeedsSim without mutating live slot first
	var ns_snap: Variant = snap.get("needs_sim", null)
	if not (ns_snap is Dictionary):
		return {"ok": false, "error": "full_needs missing needs_sim snapshot"}
	var probe_ns := NeedsSim.new(NeedsSim.MODE_OFF if ms == "off" else NeedsSim.MODE_WET_COLD)
	var ns_check := probe_ns.from_dict(player_slot, ns_snap)
	if not bool(ns_check["ok"]):
		return ns_check

	var st := _new_slot_state(player_slot)
	for fk: String in ["hunger", "thirst", "fatigue", "warmth", "cleanliness", "wetness", "cold"]:
		var fv: Variant = snap.get(fk, null)
		if (fv is bool) or not (fv is float or fv is int) or not is_finite(float(fv)) or float(fv) < 0.0 or float(fv) > 100.0:
			return {"ok": false, "error": "full_needs.%s out of [0,100]" % fk}
		st[fk] = float(fv)
	for mk: String in ["stamina_regen_mult", "will_regen_mult", "vision_blur"]:
		var mv: Variant = snap.get(mk, null)
		if (mv is bool) or not (mv is float or mv is int) or not is_finite(float(mv)):
			return {"ok": false, "error": "full_needs.%s must be finite" % mk}
		st[mk] = float(mv)
	if not (snap.get("exhausted_downed") is bool):
		return {"ok": false, "error": "full_needs.exhausted_downed must be bool"}
	st["exhausted_downed"] = bool(snap["exhausted_downed"])
	if not (snap.get("diseases") is Dictionary) or not (snap.get("cooked_buffs") is Array):
		return {"ok": false, "error": "full_needs missing diseases/cooked_buffs"}
	var dis_in: Dictionary = snap["diseases"]
	for dk in dis_in.keys():
		if not DISEASES.has(String(dk)) or not (dis_in[dk] is Dictionary):
			return {"ok": false, "error": "unknown or invalid disease entry '%s'" % str(dk)}
	st["diseases"] = dis_in.duplicate(true)
	st["cooked_buffs"] = (snap["cooked_buffs"] as Array).duplicate(true)
	st["immunities"] = (snap.get("immunities", {}) as Dictionary).duplicate(true) if snap.get("immunities") is Dictionary else {}
	st["warnings"] = (snap.get("warnings", []) as Array).duplicate(true) if snap.get("warnings") is Array else []
	st["warning_flags"] = (snap.get("warning_flags", {}) as Dictionary).duplicate(true) if snap.get("warning_flags") is Dictionary else {}
	st["chill_h"] = clampf(_finite_float(snap.get("chill_h", 0.0), 0.0), 0.0, CHILL_MOST_H)

	# Commit transactionally
	mode = StringName(ms)
	needs_sim.set_mode(NeedsSim.MODE_OFF if mode == MODE_OFF else NeedsSim.MODE_WET_COLD)
	needs_sim.from_dict(player_slot, ns_snap)
	_slots[player_slot] = st
	return {"ok": true, "error": ""}


func slot_digest(player_slot: int) -> String:
	if not is_valid_slot(player_slot):
		return ""
	var st: Dictionary = _slots[player_slot] if _slots.has(player_slot) else _new_slot_state(player_slot)
	var dis_out := {}
	var dkeys := (st["diseases"] as Dictionary).keys()
	dkeys.sort()
	for k in dkeys:
		var dr: Dictionary = (st["diseases"] as Dictionary)[k]
		dis_out[String(k)] = {
			"stage": String(dr["stage"]),
			"hrs_c": int(round(float(dr["hours_elapsed"]) * 100.0)),
			"sev_m": int(round(float(dr["severity"]) * 1000.0)),
		}
	return RealmRng.hash_variant({
		"mode": String(mode),
		"slot": player_slot,
		"needs_sim": needs_sim.slot_digest(player_slot),
		"hunger_c": int(round(float(st["hunger"]) * 100.0)),
		"thirst_c": int(round(float(st["thirst"]) * 100.0)),
		"fatigue_c": int(round(float(st["fatigue"]) * 100.0)),
		"warmth_c": int(round(float(st["warmth"]) * 100.0)),
		"clean_c": int(round(float(st["cleanliness"]) * 100.0)),
		"stam_m": int(round(float(st["stamina_regen_mult"]) * 1000.0)),
		"will_m": int(round(float(st["will_regen_mult"]) * 1000.0)),
		"downed": bool(st["exhausted_downed"]),
		"buffs": (st["cooked_buffs"] as Array).size(),
		"diseases": dis_out,
	})


func state_digest() -> String:
	var slots_d := {}
	for s: int in slot_ids():
		slots_d[str(s)] = slot_digest(s)
	return RealmRng.hash_variant({"mode": String(mode), "slots": slots_d})
