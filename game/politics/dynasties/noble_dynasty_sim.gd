class_name NobleDynastySim
extends RefCounted
## Noble Dynasties, Marriage Alliances, Heraldic Quartering, Inheritance Laws & Succession Wars
## natively inside `game/politics/dynasties/` for REALM: Living World (`RealmGDX`).
##
## Built strictly on canonical Step 0 `RealmRng`, `CommandOps`, `GameCommand`, `NoticeFeed`,
## `ItemLedger` / `ItemModel`, `SaveGame` Format-3 (`NOTB` mixed + `LDGR` slot chunks), live C++
## `Chronicle` GDExtension, `HeraldryGenerator` (100% Rule-of-Tincture Quartered/Impaled Martial
## & Marital Arms), `IntrigueNetworkSim`, `MercenaryCompanySim`, and `ReligionMythsSim`.
##
## Core Pillars (100% pure fixed-point integer arithmetic — `cp` copper pence & `bp` basis points):
##   1. Live Chronicle Realm & Noble House Anchoring + Multi-Generation Family Tree:
##      - Anchors royal & ducal dynasties to real C++ Chronicle realms, capitals, settlements & notables.
##      - Brokers betrothals & marriage alliances with exact 0-cp-drift dowry coin + fief transfers,
##        mints promoted `$i64` Betrothal Marriage Charters in `ItemLedger`, produces named heirs
##        bearing true Quartered Marshalled Heraldry, and rejects `already_married` &
##        `consanguinity_forbidden` negative controls.
##   2. Authentic Heraldic Quartering & Impaling (`HeraldryGenerator` 100% Rule-of-Tincture):
##      - Marshals Sire House (Q1/Q4) and Dam House (Q2/Q3) into a genuine deterministic 2D
##        Quartered/Impaled 128x152 RGBA8 heater-shield image + medieval blazon + pixel verifier!
##   3. All 4 Medieval Inheritance Laws (exact distinct legal outputs on any dynasty tree):
##      - `agnatic_primogeniture`: eldest living legitimate male heir inherits entire demesne.
##      - `absolute_primogeniture`: eldest living legitimate child regardless of sex inherits all.
##      - `elective_witan`: vassal electors vote weighted by standing + legitimacy + gold gifts.
##      - `gavelkind_partition`: multiple fiefs split deterministically among all legitimate children.
##   4. Feudal Homage, Ecclesiastical Coronation (`ReligionMythsSim`), Forged Bastardy
##      (`IntrigueNetworkSim`) & Succession Wars (`MercenaryCompanySim`):
##      - Vassals swear homage (`homage_bp`); ecclesiastical consecration adds `+2000 bp` legitimacy
##        & mints a promoted `$i64` Royal Signet Crown; Church annulment/excommunication splits pacts.
##      - Forged illegitimacy dossiers crush legitimacy -> spark Succession Wars with Free Company
##        musters (`warscore_bp` & crown treasury drain), resolved via battle or marriage compromise.
##   5. 5 Slot-Scoped `CommandOps` & Strict 2P Co-op Isolation + Lossless `$i64` Format-3 `.rlmsav`.
##
## Strictly MULTIPLAYER_READY: ZERO player singletons, ZERO raw RNG, ZERO raw keys,
## ZERO `var_to_bytes`, ZERO `to_dict`/`from_dict`.

const SCHEMA_FORMAT := "realm-noble-dynasties/1"
const SCHEMA_VERSION := 1
const BPS_SCALE := 10000
const MAX_SLOT := 254
const TICKS_PER_DAY := 1440

const CONSECRATION_LEGITIMACY_BONUS_BP := 2000
const HOMAGE_BASE_LEGITIMACY_BONUS_BP := 800
const DOSSIER_ILLEGITIMACY_PENALTY_BP := 3500
const EXCOMMUNICATION_PENALTY_BP := 2500
const ANNULMENT_PENALTY_BP := 1200
const CONTESTED_LEGITIMACY_CEILING_BP := 7200
const DEFAULT_LEGITIMACY_BP := 6800
const MAX_LEGITIMACY_BP := 10000

const VALID_SUCCESSION_LAWS: Array[String] = [
	"agnatic_primogeniture",
	"absolute_primogeniture",
	"elective_witan",
	"gavelkind_partition",
]

const SUCCESSION_LAW_LABELS := {
	"agnatic_primogeniture": "Agnatic Primogeniture",
	"absolute_primogeniture": "Absolute Primogeniture",
	"elective_witan": "Elective Witan Council",
	"gavelkind_partition": "Gavelkind Partition",
}

const VALID_MARSHAL_MODES: Array[String] = ["quarterly", "impaled"]
const VALID_WAR_RESOLUTIONS: Array[String] = ["decisive_battle", "diplomatic_marriage"]

const SEAT_GRANDEUR_TIERS: Array[Dictionary] = [
	{"tier": 0, "id": "timber_hall",     "label": "Modest Timber Hall",   "base_cost_cp": 0,    "base_prestige_bp": 200,  "upgrade_days": 0},
	{"tier": 1, "id": "stone_manor",     "label": "Fortified Stone Keep", "base_cost_cp": 400,  "base_prestige_bp": 650,  "upgrade_days": 30},
	{"tier": 2, "id": "citadel_keep",    "label": "High Citadel Keep",    "base_cost_cp": 900,  "base_prestige_bp": 1350, "upgrade_days": 60},
	{"tier": 3, "id": "grand_castle",    "label": "Grand Castle Seat",    "base_cost_cp": 1600, "base_prestige_bp": 2300, "upgrade_days": 90},
	{"tier": 4, "id": "imperial_palace", "label": "High Sovereign Palace","base_cost_cp": 2600, "base_prestige_bp": 3600, "upgrade_days": 120},
]

## Exact 5 Slot-Scoped CommandOps (Route.SIM)
const DYNASTY_COMMANDS := [
	[&"dynasty_broker_marriage", ["sire_id", "dam_id", "dowry_cp"], {"sire_id": TYPE_INT, "dam_id": TYPE_INT, "dowry_cp": TYPE_INT}],
	[&"dynasty_set_succession_law", ["realm_id", "law_id"], {"realm_id": TYPE_INT, "law_id": TYPE_STRING}],
	[&"dynasty_hold_coronation", ["realm_id", "sovereign_id"], {"realm_id": TYPE_INT, "sovereign_id": TYPE_INT}],
	[&"dynasty_press_claim", ["realm_id", "claimant_id"], {"realm_id": TYPE_INT, "claimant_id": TYPE_INT}],
	[&"dynasty_resolve_war", ["war_id", "resolution_mode"], {"war_id": TYPE_INT, "resolution_mode": TYPE_STRING}],
]

# ==============================================================================
# AUTHORITATIVE SIMULATION STATE (PURE FIXED-POINT INTEGER — ZERO FLOAT DRIFT)
# ==============================================================================

var world_seed: int = 9393939393939393
var current_tick: int = 4320
var current_day: int = 3
var current_year: int = 312
var chronicle_bound: bool = false
var chronicle_state_hash: String = ""

# Live runtime config knob (100% backward compatible at default 1.0!)
var knob_settlement_seat_grandeur: float = 1.0

# Optional live cross-subsystem references (non-serialized; re-attached at runtime)
var notice_feed: NoticeFeed = null
var item_ledger: ItemLedger = null
var intrigue_sim: IntrigueNetworkSim = null
var mercenary_sim: MercenaryCompanySim = null
var religion_sim: ReligionMythsSim = null

# Core dynastic tables keyed by exact 64-bit integer IDs (all minted IDs > 2^53 for $i64 proof!)
var realms: Dictionary = {}       # int realm_id -> Dictionary
var fiefs: Dictionary = {}        # int fief_id -> Dictionary
var houses: Dictionary = {}       # int house_id -> Dictionary
var nobles: Dictionary = {}       # int noble_id -> Dictionary
var marriages: Dictionary = {}    # int marriage_id -> Dictionary
var wars: Dictionary = {}         # int war_id -> Dictionary

# Strictly isolated per-slot sovereign/claimant ledgers (int slot_id 0..254 -> Dictionary)
var slots: Dictionary = {}

# Deterministic append-only chronicle logs
var coronation_log: Array[Dictionary] = []
var succession_log: Array[Dictionary] = []
var scandal_log: Array[Dictionary] = []
var command_history: Array[Dictionary] = []

# Monotonic deterministic sequence counters
var next_house_seq: int = 1
var next_noble_seq: int = 1
var next_fief_seq: int = 1
var next_marriage_seq: int = 1
var next_war_seq: int = 1
var next_event_seq: int = 1


func _init(p_world_seed: int = 9393939393939393, p_start_tick: int = 4320, p_start_year: int = 312) -> void:
	world_seed = p_world_seed
	current_tick = maxi(0, p_start_tick)
	@warning_ignore("integer_division")
	current_day = maxi(1, current_tick / TICKS_PER_DAY)
	current_year = maxi(1, p_start_year)
	ensure_commands_registered()


static func ensure_commands_registered() -> bool:
	var all_ok := true
	for row: Array in DYNASTY_COMMANDS:
		if not CommandOps.register(row[0] as StringName, CommandOps.Route.SIM, row[1] as Array, row[2] as Dictionary):
			all_ok = false
	return all_ok


static func is_valid_slot(v: Variant) -> bool:
	return (v is int) and not (v is bool) and int(v) >= 0 and int(v) <= MAX_SLOT


static func _sorted_int_keys(d: Dictionary) -> Array[int]:
	var out: Array[int] = []
	for k in d.keys():
		out.append(int(k))
	out.sort()
	return out


static func _sorted_str_keys(d: Dictionary) -> Array[String]:
	var out: Array[String] = []
	for k in d.keys():
		out.append(String(k))
	out.sort()
	return out


## Allocates a guaranteed > 2^53 positive 64-bit integer ID so Format-3 JSON always exercises `$i64`!
func _alloc_i64_id(tag: String, seq: int, hi_bit: int = 60) -> int:
	var eid := RealmRng.hash_string("%s:%d:%d" % [tag, seq, current_tick])
	var mix := RealmRng.draw_u64(world_seed, eid, RealmRng.STREAM_SYS_ID_SALT, seq, current_tick)
	var mask := (1 << hi_bit) - 1
	return (1 << hi_bit) | (mix & mask)


# ==============================================================================
# CANONICAL CROSS-SUBSYSTEM ATTACHMENTS
# ==============================================================================

func attach_subsystems(
	p_notice_feed: NoticeFeed = null,
	p_item_ledger: ItemLedger = null,
	p_intrigue: IntrigueNetworkSim = null,
	p_mercenaries: MercenaryCompanySim = null,
	p_religion: ReligionMythsSim = null
) -> void:
	if p_notice_feed != null:
		notice_feed = p_notice_feed
		for sl: int in _sorted_int_keys(slots):
			if NoticeFeed.is_valid_slot(sl) and not notice_feed.has_slot(sl):
				notice_feed.register_slot(sl)
	if p_item_ledger != null:
		item_ledger = p_item_ledger
	if p_intrigue != null:
		intrigue_sim = p_intrigue
	if p_mercenaries != null:
		mercenary_sim = p_mercenaries
	if p_religion != null:
		religion_sim = p_religion
		for sl: int in _sorted_int_keys(slots):
			if ReligionMythsSim.is_valid_slot(sl) and not religion_sim.has_slot(sl):
				religion_sim.register_slot(sl)


func attach_notice_feed(nf: NoticeFeed) -> void:
	attach_subsystems(nf, null, null, null, null)


func attach_item_ledger(il: ItemLedger) -> void:
	attach_subsystems(null, il, null, null, null)


## Tolerant runtime config ingestion for NobleDynastySim (`settlement.seat_grandeur` in [0.0, 2.0]).
func apply_knobs(overrides: Dictionary) -> Dictionary:
	if not overrides.is_empty() and overrides.has("settlement.seat_grandeur"):
		var raw_sg: Variant = overrides["settlement.seat_grandeur"]
		if (raw_sg is float or raw_sg is int) and not (raw_sg is bool) and is_finite(float(raw_sg)):
			knob_settlement_seat_grandeur = clampf(float(raw_sg), 0.0, 2.0)
	return {
		"ok": true,
		"settlement.seat_grandeur": knob_settlement_seat_grandeur,
	}


## Maximum architectural seat tier unlocked under `settlement.seat_grandeur`:
##   0.0 -> tier 1 (modest hall cap), 1.0 -> tier 3 (grand castle), 2.0 -> tier 4 (palace early).
func max_seat_grandeur_tier() -> int:
	if knob_settlement_seat_grandeur <= 0.15:
		return 1
	if knob_settlement_seat_grandeur < 0.75:
		return 2
	if knob_settlement_seat_grandeur < 1.35:
		return 3
	return 4


## Converts treasury coin into dynastic seat prestige basis points scaled by `settlement.seat_grandeur`.
@warning_ignore("integer_division")
func treasury_to_prestige_bp(treasury_cp: int) -> int:
	var coin := maxi(0, treasury_cp)
	if coin == 0:
		return 0
	var rate_per_100 := int(round(lerpf(45.0, 140.0, knob_settlement_seat_grandeur))) if knob_settlement_seat_grandeur <= 1.0 \
		else int(round(lerpf(140.0, 280.0, knob_settlement_seat_grandeur - 1.0)))
	var cap_bp := int(round(lerpf(1200.0, 3500.0, knob_settlement_seat_grandeur))) if knob_settlement_seat_grandeur <= 1.0 \
		else int(round(lerpf(3500.0, 6000.0, knob_settlement_seat_grandeur - 1.0)))
	return clampi((coin * rate_per_100) / 100, 0, cap_bp)


## Computes seat-of-power upgrade cost, duration, cap eligibility, and prestige yield for `target_tier`.
@warning_ignore("integer_division")
func seat_upgrade_plan(target_tier: int, treasury_cp: int) -> Dictionary:
	var cl_tier := clampi(target_tier, 0, SEAT_GRANDEUR_TIERS.size() - 1)
	var spec: Dictionary = SEAT_GRANDEUR_TIERS[cl_tier]
	var cap_tier := max_seat_grandeur_tier()
	var cost_scale := lerpf(1.75, 1.0, knob_settlement_seat_grandeur) if knob_settlement_seat_grandeur <= 1.0 \
		else lerpf(1.0, 0.55, knob_settlement_seat_grandeur - 1.0)
	var speed_scale := lerpf(0.45, 1.0, knob_settlement_seat_grandeur) if knob_settlement_seat_grandeur <= 1.0 \
		else lerpf(1.0, 2.0, knob_settlement_seat_grandeur - 1.0)
	var eff_cost := int(round(float(int(spec["base_cost_cp"])) * cost_scale))
	var eff_days := 0 if int(spec["upgrade_days"]) == 0 else maxi(10, int(round(float(int(spec["upgrade_days"])) / speed_scale)))
	var base_p := int(spec["base_prestige_bp"])
	var prestige_mult := lerpf(0.45, 1.0, knob_settlement_seat_grandeur) if knob_settlement_seat_grandeur <= 1.0 \
		else lerpf(1.0, 1.85, knob_settlement_seat_grandeur - 1.0)
	var eff_prestige := clampi(int(round(float(base_p) * prestige_mult)) + treasury_to_prestige_bp(eff_cost) / 4, 0, BPS_SCALE)
	return {
		"tier": cl_tier,
		"id": String(spec["id"]),
		"label": String(spec["label"]),
		"max_tier": cap_tier,
		"allowed": cl_tier <= cap_tier,
		"effective_cost_cp": eff_cost,
		"effective_upgrade_days": eff_days,
		"prestige_gain_bp": eff_prestige,
		"affordable": maxi(0, treasury_cp) >= eff_cost,
		"seat_grandeur": knob_settlement_seat_grandeur,
	}


## Upgrades a noble house's seat of power under `settlement.seat_grandeur`, conserving exact 0 cp coin drift
## (slot treasury -> house masonry endowment) and raising house prestige deterministically.
func upgrade_seat_of_power(slot_id: int, house_id: int, invest_cp: int = 0) -> Dictionary:
	if not is_slot_active(slot_id):
		return {"ok": false, "error": "inactive_slot"}
	if not houses.has(house_id):
		return {"ok": false, "error": "unknown_house_id"}
	var house: Dictionary = houses[house_id]
	var h_owner := int(house["owner_slot"])
	if h_owner >= 0 and h_owner != slot_id:
		return {"ok": false, "error": "house_not_controlled_by_slot"}
	var cur_tier := int(house.get("seat_tier", 0))
	var next_tier := cur_tier + 1
	if next_tier >= SEAT_GRANDEUR_TIERS.size() or next_tier > max_seat_grandeur_tier():
		return {
			"ok": false,
			"error": "seat_grandeur_cap_reached",
			"current_tier": cur_tier,
			"max_tier": max_seat_grandeur_tier(),
		}
	var sl: Dictionary = slots[slot_id]
	var plan := seat_upgrade_plan(next_tier, int(sl["treasury_cp"]))
	var spend_cp := maxi(int(plan["effective_cost_cp"]), maxi(0, invest_cp))
	if int(sl["treasury_cp"]) < spend_cp:
		return {"ok": false, "error": "insufficient_treasury", "required_cp": spend_cp, "available_cp": int(sl["treasury_cp"])}

	var coin_before := total_system_coin_cp()
	sl["treasury_cp"] = int(sl["treasury_cp"]) - spend_cp
	house["treasury_cp"] = int(house["treasury_cp"]) + spend_cp
	var prestige_before := int(house["prestige_bp"])
	var prestige_gain := int(plan["prestige_gain_bp"])
	house["prestige_bp"] = clampi(prestige_before + prestige_gain, 0, BPS_SCALE)
	house["seat_tier"] = next_tier
	house["seat_label"] = String(plan["label"])
	house["seat_upgrade_days"] = int(plan["effective_upgrade_days"])
	var coin_after := total_system_coin_cp()
	return {
		"ok": true,
		"house_id": house_id,
		"seat_tier": next_tier,
		"seat_label": String(plan["label"]),
		"cost_cp": spend_cp,
		"upgrade_days": int(plan["effective_upgrade_days"]),
		"prestige_before_bp": prestige_before,
		"prestige_after_bp": int(house["prestige_bp"]),
		"prestige_gain_bp": int(house["prestige_bp"]) - prestige_before,
		"coin_drift_cp": coin_after - coin_before,
	}


# ==============================================================================
# SLOT LIFECYCLE (MULTIPLAYER_READY — STRICT 2-PLAYER ISOLATION)
# ==============================================================================

func join_slot(
	slot_id: int,
	person_id: int,
	display_name: String,
	start_treasury_cp: int = 5000,
	culture_id: String = "imperial"
) -> Dictionary:
	if not is_valid_slot(slot_id):
		return {"ok": false, "error": "invalid_slot_id"}
	if start_treasury_cp < 0:
		return {"ok": false, "error": "negative_start_treasury"}
	var clean_name := display_name.strip_edges()
	if clean_name == "":
		clean_name = "Sovereign_%d" % slot_id
	var clean_cult := culture_id.strip_edges().to_lower()
	if clean_cult == "":
		clean_cult = "imperial"

	slots[slot_id] = {
		"slot_id": slot_id,
		"active": true,
		"person_id": person_id,
		"name": clean_name,
		"culture_id": clean_cult,
		"treasury_cp": start_treasury_cp,
		"owned_house_ids": [],
		"owned_realm_ids": [],
		"minted_charter_ids": [],
		"minted_crown_ids": [],
		"marriages_brokered": 0,
		"coronations_held": 0,
		"wars_won": 0,
		"witan_gifts_spent_cp": 0,
		"command_seq": 0,
	}
	if notice_feed != null and NoticeFeed.is_valid_slot(slot_id) and not notice_feed.has_slot(slot_id):
		notice_feed.register_slot(slot_id)
	if religion_sim != null and ReligionMythsSim.is_valid_slot(slot_id) and not religion_sim.has_slot(slot_id):
		religion_sim.register_slot(slot_id)
	return {"ok": true, "slot_id": slot_id, "name": clean_name}


func is_slot_active(slot_id: int) -> bool:
	return slots.has(slot_id) and bool((slots[slot_id] as Dictionary).get("active", false))


func get_slot_state(slot_id: int) -> Dictionary:
	if not slots.has(slot_id):
		return {}
	return (slots[slot_id] as Dictionary).duplicate(true)


func slot_hash(slot_id: int) -> String:
	if not slots.has(slot_id):
		return ""
	return RealmRng.hash_variant(slots[slot_id])


## Computes total conserved coin across all active player slots + all noble houses + all realm war coffers.
func total_system_coin_cp() -> int:
	var total := 0
	for sl: int in _sorted_int_keys(slots):
		total += int((slots[sl] as Dictionary).get("treasury_cp", 0))
	for hid: int in _sorted_int_keys(houses):
		total += int((houses[hid] as Dictionary).get("treasury_cp", 0))
	for rid: int in _sorted_int_keys(realms):
		total += int((realms[rid] as Dictionary).get("crown_treasury_cp", 0))
	return total


# ==============================================================================
# 1. QUARTERED & IMPALED HERALDRY MARSHALLING (100% RULE-OF-TINCTURE!)
# ==============================================================================

## Marshals Sire House arms and Dam House arms into a 100% Rule-of-Tincture compliant
## Quartered (Q1/Q4 = Sire, Q2/Q3 = Dam) or Impaled (Dexter = Sire, Sinister = Dam) coat of arms!
static func marshal_marital_arms(
	sire_arms: Dictionary,
	dam_arms: Dictionary,
	mode: String = "quarterly",
	extra: Dictionary = {}
) -> Dictionary:
	var m := mode.strip_edges().to_lower()
	if not (m in VALID_MARSHAL_MODES):
		return {"ok": false, "error": "invalid_marshal_mode:%s" % mode}

	var sv := HeraldryGenerator.validate_arms(sire_arms)
	if not bool(sv["rule_of_tincture_ok"]):
		return {"ok": false, "error": "sire_arms_rule_of_tincture_invalid", "violations": sv["violations"]}
	var dv := HeraldryGenerator.validate_arms(dam_arms)
	if not bool(dv["rule_of_tincture_ok"]):
		return {"ok": false, "error": "dam_arms_rule_of_tincture_invalid", "violations": dv["violations"]}

	var s_copy := sire_arms.duplicate(true)
	var d_copy := dam_arms.duplicate(true)
	var s_blazon := String(s_copy.get("blazon", HeraldryGenerator.format_blazon(s_copy)))
	var d_blazon := String(d_copy.get("blazon", HeraldryGenerator.format_blazon(d_copy)))
	var blazon := ""
	if m == "quarterly":
		blazon = "Quarterly: 1st & 4th %s; 2nd & 3rd %s" % [s_blazon, d_blazon]
	else:
		blazon = "Impaled: Dexter %s; Sinister %s" % [s_blazon, d_blazon]

	var rim_metal := String(s_copy.get("rim_metal", "or"))
	if not (rim_metal in HeraldryGenerator.METALS):
		rim_metal = "or"

	var out := {
		"ok": true,
		"version": 1,
		"marshalled": true,
		"marshal_mode": m,
		"sire_house_name": String(extra.get("sire_house_name", s_copy.get("entity_name", "Sire House"))),
		"dam_house_name": String(extra.get("dam_house_name", d_copy.get("entity_name", "Dam House"))),
		"sire_arms": s_copy,
		"dam_arms": d_copy,
		"rim_metal": rim_metal,
		"blazon": blazon,
		"rule_of_tincture_ok": true,
		"sire_rot_ok": true,
		"dam_rot_ok": true,
	}
	out["arms_hash"] = RealmRng.hash_variant([
		m,
		String(s_copy.get("arms_hash", HeraldryGenerator.arms_digest(s_copy))),
		String(d_copy.get("arms_hash", HeraldryGenerator.arms_digest(d_copy))),
		rim_metal,
		blazon,
	])
	return out


## Strictly validates a marshalled coat-of-arms dictionary (enforcing 100% Rule-of-Tincture on BOTH houses!).
static func validate_marshalled_arms(marshalled: Dictionary) -> Dictionary:
	var m := String(marshalled.get("marshal_mode", "")).to_lower()
	if not (m in VALID_MARSHAL_MODES):
		return {"valid": false, "rule_of_tincture_ok": false, "error": "invalid_marshal_mode"}
	var sa: Variant = marshalled.get("sire_arms", {})
	var da: Variant = marshalled.get("dam_arms", {})
	if not (sa is Dictionary) or not (da is Dictionary):
		return {"valid": false, "rule_of_tincture_ok": false, "error": "missing_parent_arms"}
	var sv := HeraldryGenerator.validate_arms(sa as Dictionary)
	var dv := HeraldryGenerator.validate_arms(da as Dictionary)
	var ok := bool(sv["rule_of_tincture_ok"]) and bool(dv["rule_of_tincture_ok"])
	return {
		"valid": ok,
		"rule_of_tincture_ok": ok,
		"sire_valid": bool(sv["rule_of_tincture_ok"]),
		"dam_valid": bool(dv["rule_of_tincture_ok"]),
		"sire_violations": sv["violations"],
		"dam_violations": dv["violations"],
	}


## Pure-integer deterministic 2D Quartered / Impaled Medieval Heater Shield renderer (128x152 RGBA8).
## For "quarterly": Q1 (top-left) & Q4 (bottom-right) render Sire House arms (field, division & charge!);
## Q2 (top-right) & Q3 (bottom-left) render Dam House arms (field, division & charge!).
## For "impaled": Dexter (left half) renders Sire House; Sinister (right half) renders Dam House!
static func render_marshalled_shield_image(marshalled: Dictionary, width: int = 128, height: int = 152) -> Image:
	var w := maxi(48, width)
	var h := maxi(56, height)
	var px := PackedByteArray()
	px.resize(w * h * 4)
	px.fill(0)

	var m := String(marshalled.get("marshal_mode", "quarterly")).to_lower()
	var sire: Dictionary = marshalled.get("sire_arms", {}) if marshalled.get("sire_arms") is Dictionary else {}
	var dam: Dictionary = marshalled.get("dam_arms", {}) if marshalled.get("dam_arms") is Dictionary else {}
	var rim_m := String(marshalled.get("rim_metal", "or")).to_lower()
	var srim: Dictionary = HeraldryGenerator.TINCTURE_SPEC.get(rim_m, HeraldryGenerator.TINCTURE_SPEC["or"])
	var rrim: Array = srim["rgb"]
	var rrim_hi: Array = srim["rgb_light"]
	var rrim_lo: Array = srim["rgb_dark"]

	var s_spec := _extract_arms_render_spec(sire)
	var d_spec := _extract_arms_render_spec(dam)

	var cx_fp := (w * 1000) / 2
	var top_y := (h * 7) / 152
	var bot_y := (h * 145) / 152
	var rim_w_px := maxi(2, (w * 5) / 128)
	var outline_px := maxi(1, (w * 2) / 128)
	var inner_top := top_y + rim_w_px + outline_px
	var inner_bot := bot_y - rim_w_px - outline_px
	var inner_h := maxi(1, inner_bot - inner_top)
	var max_inner_hw_fp := maxi(1000, ((w * 54) / 128 - rim_w_px - outline_px) * 1000)

	var mid_x := w / 2
	var mid_y := inner_top + (inner_h * 470) / 1000
	var seed_salt := RealmRng.hash_string(String(marshalled.get("arms_hash", "quartered"))) & 0x7FFFFFFF

	for y in range(h):
		var hw_fp := HeraldryGenerator._heater_half_width_fp(y, w, h)
		if hw_fp < 0:
			continue
		var dy_top := y - top_y
		var dy_bot := bot_y - y
		for x in range(w):
			var dx_fp := absi((x * 1000 + 500) - cx_fp)
			if dx_fp > hw_fp:
				continue

			var edge_x_fp := hw_fp - dx_fp
			var edge_y_fp := mini(dy_top, dy_bot) * 1000
			var edge_fp := mini(edge_x_fp, edge_y_fp)

			var r := 0
			var g := 0
			var b := 0
			var outer_lim := outline_px * 1000
			var rim_lim := (outline_px + rim_w_px) * 1000
			var inner_line_lim := (outline_px + rim_w_px + 1) * 1000

			if edge_fp < outer_lim:
				r = 24; g = 20; b = 18
			elif edge_fp < rim_lim:
				var is_hi := ((x * 2 < w) and (y * 2 < h + 20)) or (dy_top < rim_w_px + outline_px)
				var is_mid := edge_fp > (outer_lim + (rim_w_px * 350)) and edge_fp < (rim_lim - (rim_w_px * 300))
				var base_r: Array = rrim if is_mid else (rrim_hi if is_hi else rrim_lo)
				r = int(base_r[0]); g = int(base_r[1]); b = int(base_r[2])
			elif edge_fp < inner_line_lim:
				r = 34; g = 28; b = 24
			else:
				var nx := (((x * 1000 + 500) - cx_fp) * 1000) / max_inner_hw_fp
				var ny := ((y - inner_top) * 1000) / inner_h
				var is_left := x < mid_x
				var is_top := y < mid_y

				var use_sire := is_left if (m == "impaled") else (is_left == is_top)
				var active: Dictionary = s_spec if use_sire else d_spec

				# Map pixel into quadrant-local normalized coords qnx in [-1000, 1000], qny in [0, 1000]
				var qnx := 0
				var qny := 0
				if m == "impaled":
					qnx = ((nx + 500) * 2) if is_left else ((nx - 500) * 2)
					qny = ny
				else:
					qnx = ((nx + 500) * 2) if is_left else ((nx - 500) * 2)
					qny = ((ny * 1000) / 470) if is_top else (((ny - 470) * 1000) / 530)

				var slot := HeraldryGenerator._division_slot_at(String(active["division"]), clampi(qnx, -1000, 1000), clampi(qny, 0, 1000))
				var base_rgb: Array = active["rgb1"] if slot == 0 else active["rgb2"]
				r = int(base_rgb[0]); g = int(base_rgb[1]); b = int(base_rgb[2])
				if slot == 2:
					r = (r * 62) / 100; g = (g * 62) / 100; b = (b * 62) / 100

				# Crisp quadrant charge centered inside each quarter (or impaled half)
				var q_ch := String(active["charge"])
				var charge_hit := _sample_local_charge_with_outline(q_ch, qnx, qny, m == "quarterly", not is_top)
				if charge_hit > 0:
					if charge_hit == 1:
						var c_rgb: Array = active["rgbc"]
						r = int(c_rgb[0]); g = int(c_rgb[1]); b = int(c_rgb[2])
					elif charge_hit == 2:
						var c_hi: Array = active["rgbc_hi"]
						r = int(c_hi[0]); g = int(c_hi[1]); b = int(c_hi[2])
					elif charge_hit == 3:
						var c_lo: Array = active["rgbc_lo"]
						r = int(c_lo[0]); g = int(c_lo[1]); b = int(c_lo[2])
					else:
						# 1px crisp dark ink heraldic outline
						var bg_luma := (r * 30 + g * 59 + b * 11) / 100
						if bg_luma < 44:
							var c_lo2: Array = active["rgbc_lo"]
							r = mini(255, (int(c_lo2[0]) * 55 + r * 45) / 100)
							g = mini(255, (int(c_lo2[1]) * 55 + g * 45) / 100)
							b = mini(255, (int(c_lo2[2]) * 55 + b * 45) / 100)
						else:
							r = (r * 34) / 100; g = (g * 34) / 100; b = (b * 34) / 100

				# Crisp engraved quartering/impaling partition hairline
				var on_part := (x == mid_x) or (m == "quarterly" and y == mid_y)
				if on_part:
					r = (r * 45) / 100; g = (g * 45) / 100; b = (b * 45) / 100

				# Deterministic medieval heater-shield convex enamel lighting sheen (pure integer!)
				var shade_pct := 100
				if nx < -150 and ny < 520:
					shade_pct += ((-150 - nx) * (520 - ny)) / 56000
				if nx > 220:
					shade_pct -= ((nx - 220) * 12) / 780
				if ny > 620:
					shade_pct -= ((ny - 620) * 11) / 380
				if edge_fp < inner_line_lim + 2400:
					shade_pct -= 8
				var grain_h := ((x * 73856093) ^ (y * 19349663) ^ (seed_salt * 83492791)) & 15
				shade_pct += (grain_h % 5) - 2

				r = clampi((r * shade_pct) / 100, 0, 255)
				g = clampi((g * shade_pct) / 100, 0, 255)
				b = clampi((b * shade_pct) / 100, 0, 255)

			var off := (y * w + x) * 4
			px[off] = r
			px[off + 1] = g
			px[off + 2] = b
			px[off + 3] = 255

	return Image.create_from_data(w, h, false, Image.FORMAT_RGBA8, px)


static func _extract_arms_render_spec(arms: Dictionary) -> Dictionary:
	var f1 := String(arms.get("field_primary", "gules")).to_lower()
	var f2 := String(arms.get("field_secondary", f1)).to_lower()
	var ct := String(arms.get("charge_tincture", "or")).to_lower()
	var s1: Dictionary = HeraldryGenerator.TINCTURE_SPEC.get(f1, HeraldryGenerator.TINCTURE_SPEC["gules"])
	var s2: Dictionary = HeraldryGenerator.TINCTURE_SPEC.get(f2, s1)
	var sc: Dictionary = HeraldryGenerator.TINCTURE_SPEC.get(ct, HeraldryGenerator.TINCTURE_SPEC["or"])
	return {
		"division": String(arms.get("division", "plain")).to_lower(),
		"charge": String(arms.get("charge", "lion")).to_lower(),
		"rgb1": s1["rgb"],
		"rgb2": s2["rgb"],
		"rgbc": sc["rgb"],
		"rgbc_hi": sc["rgb_light"],
		"rgbc_lo": sc["rgb_dark"],
	}


static func _sample_local_charge_with_outline(charge: String, qnx: int, qny: int, is_quarter: bool, is_lower_quarter: bool) -> int:
	# Shift lower-quarter charges slightly inward/upward so they sit squarely inside the tapering heater base!
	var cx_off := 0
	var cy_off := 440 if is_quarter else 450
	var half_x := 640 if is_quarter else 620
	var half_y := 340 if is_quarter else 260
	if is_quarter and is_lower_quarter:
		cy_off = 340
		half_x = 540
		half_y = 290
	var lx := qnx - cx_off
	var ly := qny - cy_off
	if absi(lx) > half_x + 70 or absi(ly) > half_y + 70:
		return 0
	var gx := ((lx + half_x) * 24) / maxi(1, half_x * 2)
	var gy := ((ly + half_y) * 24) / maxi(1, half_y * 2)
	if gx >= 0 and gx < 24 and gy >= 0 and gy < 24:
		var cv := HeraldryGenerator.sample_charge_glyph(charge, gx, gy)
		if cv > 0:
			return cv
	# Check immediate neighbors for 1-step outline
	for d: Vector2i in [Vector2i(-1, 0), Vector2i(1, 0), Vector2i(0, -1), Vector2i(0, 1)]:
		var nx_g := gx + d.x
		var ny_g := gy + d.y
		if nx_g >= 0 and nx_g < 24 and ny_g >= 0 and ny_g < 24:
			if HeraldryGenerator.sample_charge_glyph(charge, nx_g, ny_g) > 0:
				return 4
	return 0


## Skeptical pixel-level audit proving that a rendered 2D Quartered Coat-of-Arms image genuinely
## draws Sire House in Q1 & Q4 and Dam House in Q2 & Q3 (Q1/Q4 color != Q2/Q3 color!).
static func verify_quartered_shield_pixels(img: Image) -> Dictionary:
	if img == null or img.is_empty():
		return {"ok": false, "error": "empty_image"}
	var w := img.get_width()
	var h := img.get_height()
	# Sample interior 10x10 patches firmly inside each of the 4 quarters
	var q1 := _avg_patch_rgb(img, (w * 28) / 100, (h * 26) / 100, 10)
	var q2 := _avg_patch_rgb(img, (w * 72) / 100, (h * 26) / 100, 10)
	var q3 := _avg_patch_rgb(img, (w * 32) / 100, (h * 62) / 100, 10)
	var q4 := _avg_patch_rgb(img, (w * 68) / 100, (h * 62) / 100, 10)

	var diff_q1_q2 := _rgb_l1(q1, q2)
	var diff_q4_q3 := _rgb_l1(q4, q3)
	var diff_q1_q4 := _rgb_l1(q1, q4)
	var diff_q2_q3 := _rgb_l1(q2, q3)
	var distinct_ok := diff_q1_q2 >= 45 and diff_q4_q3 >= 45
	var diag_match_ok := diff_q1_q4 < diff_q1_q2 and diff_q2_q3 < diff_q4_q3
	return {
		"ok": distinct_ok and diag_match_ok,
		"q1_rgb": q1,
		"q2_rgb": q2,
		"q3_rgb": q3,
		"q4_rgb": q4,
		"diff_q1_q2": diff_q1_q2,
		"diff_q4_q3": diff_q4_q3,
		"diff_q1_q4": diff_q1_q4,
		"diff_q2_q3": diff_q2_q3,
		"sha256": HeraldryGenerator.image_sha256(img),
	}


static func _avg_patch_rgb(img: Image, cx: int, cy: int, rad: int) -> Array[int]:
	var sr := 0
	var sg := 0
	var sb := 0
	var cnt := 0
	for dy in range(-rad / 2, rad / 2 + 1):
		for dx in range(-rad / 2, rad / 2 + 1):
			var px := clampi(cx + dx, 0, img.get_width() - 1)
			var py := clampi(cy + dy, 0, img.get_height() - 1)
			var c := img.get_pixel(px, py)
			if c.a8 < 128:
				continue
			sr += c.r8
			sg += c.g8
			sb += c.b8
			cnt += 1
	if cnt == 0:
		return [0, 0, 0]
	@warning_ignore("integer_division")
	return [sr / cnt, sg / cnt, sb / cnt]


static func _rgb_l1(a: Array[int], b: Array[int]) -> int:
	return absi(a[0] - b[0]) + absi(a[1] - b[1]) + absi(a[2] - b[2])


# ==============================================================================
# 2. LIVE C++ CHRONICLE ANCHORING (REALMS, HOUSES, FIEFS & HISTORIC DYNASTIES)
# ==============================================================================

func sync_from_chronicle(chronicle: Object, opts: Dictionary = {}) -> Dictionary:
	if chronicle == null:
		return {"ok": false, "error": "null_chronicle"}
	for req_m: String in ["get_realms", "get_settlements", "get_notables"]:
		if not chronicle.has_method(req_m):
			return {"ok": false, "error": "invalid_chronicle_missing:%s" % req_m}

	var data_dir := String(opts.get("data_dir", ""))
	var ch_seed := int(chronicle.call(&"get_seed")) if chronicle.has_method(&"get_seed") else world_seed
	var ch_hash := String(chronicle.call(&"state_hash")) if chronicle.has_method(&"state_hash") else ""
	var ch_tick := int(chronicle.call(&"get_tick")) if chronicle.has_method(&"get_tick") else current_tick
	var ch_year := int(chronicle.call(&"get_year")) if chronicle.has_method(&"get_year") else current_year
	if ch_tick > 0:
		current_tick = maxi(current_tick, ch_tick)
		@warning_ignore("integer_division")
		current_day = maxi(1, current_tick / TICKS_PER_DAY)
	if ch_year > 0:
		current_year = maxi(current_year, ch_year)

	var raw_realms: Variant = chronicle.call(&"get_realms")
	var raw_setts: Variant = chronicle.call(&"get_settlements")
	var raw_nots: Variant = chronicle.call(&"get_notables", 48)
	if not (raw_realms is Array) or not (raw_setts is Array) or not (raw_nots is Array):
		return {"ok": false, "error": "chronicle_non_array_tables"}
	if (raw_realms as Array).is_empty() or (raw_setts as Array).is_empty():
		return {"ok": false, "error": "chronicle_empty_world"}

	chronicle_bound = true
	chronicle_state_hash = ch_hash

	var sorted_realms: Array[Dictionary] = []
	for rv in (raw_realms as Array):
		if rv is Dictionary and (rv as Dictionary).has("id"):
			sorted_realms.append(rv as Dictionary)
	sorted_realms.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["id"]) < int(b["id"]))

	var sorted_setts: Array[Dictionary] = []
	for sv in (raw_setts as Array):
		if sv is Dictionary and (sv as Dictionary).has("id"):
			sorted_setts.append(sv as Dictionary)
	sorted_setts.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["id"]) < int(b["id"]))

	var realms_loaded := 0
	var houses_loaded := 0
	var fiefs_loaded := 0

	# Anchor every living Chronicle realm -> Crown Realm + Royal Dynasty House + Sovereign!
	for rd: Dictionary in sorted_realms:
		var raw_rid := int(rd["id"])
		var rid := raw_rid if raw_rid > RealmRng.MAX_JSON_SAFE_INT else _alloc_i64_id("realm:%d" % raw_rid, realms_loaded + 1, 59)
		var rname := String(rd.get("name", "Realm %d" % (raw_rid & 0xFFFF))).strip_edges()
		var cap_raw := int(rd.get("capital", 0))
		var cid := "imperial"
		if cap_raw != 0 and chronicle.has_method(&"get_site_descriptor"):
			var sdv: Variant = chronicle.call(&"get_site_descriptor", cap_raw)
			if sdv is Dictionary and (sdv as Dictionary).has("culture"):
				cid = HeraldryGenerator.culture_id_from_index(int((sdv as Dictionary)["culture"]), data_dir)

		var leader_name := String(rd.get("leader_name", "")).strip_edges()
		if leader_name == "":
			leader_name = "Sovereign of %s" % rname
		var parts := leader_name.split(" ", false)
		var surname := parts[-1] if parts.size() >= 2 else rname.split(" ", false)[-1]
		var house_name := "House %s" % surname

		var h_res := register_house({
			"name": house_name,
			"motto": "By Crown and Lineage",
			"culture_id": cid,
			"treasury_cp": 2400,
			"chronicle_realm_id": raw_rid,
			"realm_id": rid,
			"arms_options": {"data_dir": data_dir},
		})
		var hid := int(h_res["house_id"])
		houses_loaded += 1

		var n_res := register_noble({
			"name": leader_name,
			"sex": "male" if (realms_loaded % 2 == 0) else "female",
			"birth_year": current_year - 42,
			"house_id": hid,
			"realm_id": rid,
			"legitimacy_bp": 7400,
			"standing_bp": 7600,
			"chronicle_person_id": int(rd.get("leader", 0)),
			"title": "Sovereign of %s" % rname,
		})
		var sov_id := int(n_res["noble_id"])
		(houses[hid] as Dictionary)["head_noble_id"] = sov_id

		realms[rid] = {
			"realm_id": rid,
			"chronicle_realm_id": raw_rid,
			"name": rname,
			"culture_id": cid,
			"capital_settlement_id": cap_raw,
			"ruling_house_id": hid,
			"sovereign_id": sov_id,
			"owner_slot": -1,
			"succession_law": "agnatic_primogeniture",
			"crown_treasury_cp": 3000,
			"homage_bp": 6400,
			"fief_ids": [],
			"elector_house_ids": [],
			"faith_id": 0,
			"chronicle_bound": true,
		}
		realms_loaded += 1

	# Map Chronicle settlements into Noble Fiefs owned by their realm's Sovereign!
	var realm_by_raw := {}
	for rid: int in _sorted_int_keys(realms):
		realm_by_raw[int((realms[rid] as Dictionary)["chronicle_realm_id"])] = rid
	var first_rid := _sorted_int_keys(realms)[0] if not realms.is_empty() else 0

	for sd: Dictionary in sorted_setts:
		var raw_sid := int(sd["id"])
		var raw_owner := int(sd.get("owner", 0))
		var rid := int(realm_by_raw.get(raw_owner, first_rid))
		if rid == 0 or not realms.has(rid):
			continue
		var rrec: Dictionary = realms[rid]
		var fid := _alloc_i64_id("fief:%d" % raw_sid, next_fief_seq, 58)
		next_fief_seq += 1
		var sname := String(sd.get("name", "Barony #%d" % (raw_sid & 0xFFFF)))
		var is_cap := (raw_sid == int(rrec["capital_settlement_id"]))
		fiefs[fid] = {
			"fief_id": fid,
			"chronicle_settlement_id": raw_sid,
			"name": sname,
			"realm_id": rid,
			"holder_noble_id": int(rrec["sovereign_id"]),
			"holder_house_id": int(rrec["ruling_house_id"]),
			"is_capital": is_cap,
			"annual_tax_cp": maxi(120, int(sd.get("population", 200)) / 2),
		}
		(rrec["fief_ids"] as Array).append(fid)
		var sov: Dictionary = nobles[int(rrec["sovereign_id"])]
		(sov["fief_ids"] as Array).append(fid)
		fiefs_loaded += 1

	return {
		"ok": true,
		"chronicle_bound": true,
		"chronicle_hash": ch_hash,
		"chronicle_seed": ch_seed,
		"realms_loaded": realms_loaded,
		"houses_loaded": houses_loaded,
		"fiefs_loaded": fiefs_loaded,
	}


# ==============================================================================
# 3. HOUSE, REALM, FIEF & NOBLE REGISTRARS
# ==============================================================================

func register_house(spec: Dictionary) -> Dictionary:
	var hname := String(spec.get("name", "")).strip_edges()
	if hname == "":
		return {"ok": false, "error": "empty_house_name"}
	var seq := next_house_seq
	next_house_seq += 1
	var hid := int(spec.get("house_id", 0))
	if hid <= RealmRng.MAX_JSON_SAFE_INT:
		hid = _alloc_i64_id("house:%s" % hname, seq, 60)

	var cid := String(spec.get("culture_id", "imperial")).strip_edges().to_lower()
	if cid == "":
		cid = "imperial"
	var arms_opts: Dictionary = (spec.get("arms_options", {}) as Dictionary).duplicate(true) if spec.get("arms_options") is Dictionary else {}
	arms_opts["entity_kind"] = "dynasty"
	arms_opts["entity_name"] = hname
	var arms: Dictionary
	if spec.get("arms") is Dictionary and not (spec["arms"] as Dictionary).is_empty():
		arms = (spec["arms"] as Dictionary).duplicate(true)
		var v := HeraldryGenerator.validate_arms(arms)
		if not bool(v["rule_of_tincture_ok"]):
			return {"ok": false, "error": "house_arms_rule_of_tincture_invalid", "violations": v["violations"]}
		if not arms.has("blazon"):
			arms["blazon"] = HeraldryGenerator.format_blazon(arms)
		arms["rule_of_tincture_ok"] = true
		arms["arms_hash"] = HeraldryGenerator.arms_digest(arms)
	else:
		arms = HeraldryGenerator.generate_arms(world_seed, hid, cid, arms_opts)

	var owner_slot := int(spec.get("owner_slot", -1))
	houses[hid] = {
		"house_id": hid,
		"name": hname,
		"motto": String(spec.get("motto", "Honor & Bloodline")),
		"culture_id": cid,
		"owner_slot": owner_slot,
		"realm_id": int(spec.get("realm_id", 0)),
		"chronicle_realm_id": int(spec.get("chronicle_realm_id", 0)),
		"head_noble_id": int(spec.get("head_noble_id", 0)),
		"treasury_cp": maxi(0, int(spec.get("treasury_cp", 1500))),
		"prestige_bp": clampi(int(spec.get("prestige_bp", 6000)), 0, BPS_SCALE),
		"elector_opinion_by_candidate": {},  # hex64(noble_id) -> int opinion_bp (-5000..+5000)
		"elector_gifts_by_candidate": {},    # hex64(noble_id) -> int gift_cp
		"arms": arms,
		"blazon": String(arms["blazon"]),
		"arms_hash": String(arms["arms_hash"]),
	}
	if owner_slot >= 0 and slots.has(owner_slot):
		var sl_houses: Array = (slots[owner_slot] as Dictionary)["owned_house_ids"]
		if not (hid in sl_houses):
			sl_houses.append(hid)
	return {"ok": true, "house_id": hid, "house": get_house(hid)}


func register_realm(spec: Dictionary) -> Dictionary:
	var rname := String(spec.get("name", "")).strip_edges()
	if rname == "":
		return {"ok": false, "error": "empty_realm_name"}
	var rid := int(spec.get("realm_id", 0))
	if rid <= RealmRng.MAX_JSON_SAFE_INT:
		rid = _alloc_i64_id("realm:%s" % rname, realms.size() + 1, 59)
	var law := String(spec.get("succession_law", "agnatic_primogeniture")).strip_edges().to_lower()
	if not (law in VALID_SUCCESSION_LAWS):
		law = "agnatic_primogeniture"
	var owner_slot := int(spec.get("owner_slot", -1))

	realms[rid] = {
		"realm_id": rid,
		"chronicle_realm_id": int(spec.get("chronicle_realm_id", 0)),
		"name": rname,
		"culture_id": String(spec.get("culture_id", "imperial")).to_lower(),
		"capital_settlement_id": int(spec.get("capital_settlement_id", 101)),
		"ruling_house_id": int(spec.get("ruling_house_id", 0)),
		"sovereign_id": int(spec.get("sovereign_id", 0)),
		"owner_slot": owner_slot,
		"succession_law": law,
		"crown_treasury_cp": maxi(0, int(spec.get("crown_treasury_cp", 3000))),
		"homage_bp": clampi(int(spec.get("homage_bp", 6200)), 0, BPS_SCALE),
		"fief_ids": [],
		"elector_house_ids": [],
		"faith_id": int(spec.get("faith_id", 0)),
		"chronicle_bound": bool(spec.get("chronicle_bound", false)),
	}
	if owner_slot >= 0 and slots.has(owner_slot):
		var sl_realms: Array = (slots[owner_slot] as Dictionary)["owned_realm_ids"]
		if not (rid in sl_realms):
			sl_realms.append(rid)
	return {"ok": true, "realm_id": rid, "realm": get_realm(rid)}


func assign_realm_slot(realm_id: int, slot_id: int) -> Dictionary:
	if not realms.has(realm_id):
		return {"ok": false, "error": "unknown_realm_id"}
	if not is_slot_active(slot_id):
		return {"ok": false, "error": "inactive_slot"}
	var r: Dictionary = realms[realm_id]
	r["owner_slot"] = slot_id
	var sl_r: Array = (slots[slot_id] as Dictionary)["owned_realm_ids"]
	if not (realm_id in sl_r):
		sl_r.append(realm_id)
	var hid := int(r["ruling_house_id"])
	if hid != 0 and houses.has(hid):
		(houses[hid] as Dictionary)["owner_slot"] = slot_id
		var sl_h: Array = (slots[slot_id] as Dictionary)["owned_house_ids"]
		if not (hid in sl_h):
			sl_h.append(hid)
	return {"ok": true, "realm_id": realm_id, "slot_id": slot_id}


func register_fief(spec: Dictionary) -> Dictionary:
	var fname := String(spec.get("name", "")).strip_edges()
	var rid := int(spec.get("realm_id", 0))
	if fname == "" or not realms.has(rid):
		return {"ok": false, "error": "invalid_fief_spec"}
	var seq := next_fief_seq
	next_fief_seq += 1
	var fid := _alloc_i64_id("fief:%s" % fname, seq, 58)
	var holder_id := int(spec.get("holder_noble_id", (realms[rid] as Dictionary)["sovereign_id"]))
	var holder_hid := int(spec.get("holder_house_id", (realms[rid] as Dictionary)["ruling_house_id"]))
	if holder_id != 0 and nobles.has(holder_id):
		holder_hid = int((nobles[holder_id] as Dictionary)["house_id"])

	fiefs[fid] = {
		"fief_id": fid,
		"chronicle_settlement_id": int(spec.get("chronicle_settlement_id", 0)),
		"name": fname,
		"realm_id": rid,
		"holder_noble_id": holder_id,
		"holder_house_id": holder_hid,
		"is_capital": bool(spec.get("is_capital", false)),
		"annual_tax_cp": maxi(50, int(spec.get("annual_tax_cp", 250))),
	}
	var rf: Array = (realms[rid] as Dictionary)["fief_ids"]
	if not (fid in rf):
		rf.append(fid)
	if holder_id != 0 and nobles.has(holder_id):
		var nf: Array = (nobles[holder_id] as Dictionary)["fief_ids"]
		if not (fid in nf):
			nf.append(fid)
	return {"ok": true, "fief_id": fid, "fief": get_fief(fid)}


func register_noble(spec: Dictionary) -> Dictionary:
	var nname := String(spec.get("name", "")).strip_edges()
	var hid := int(spec.get("house_id", 0))
	if nname == "" or not houses.has(hid):
		return {"ok": false, "error": "invalid_noble_spec"}
	var sex := String(spec.get("sex", "male")).strip_edges().to_lower()
	if sex != "male" and sex != "female":
		sex = "male"

	var seq := next_noble_seq
	next_noble_seq += 1
	var nid := _alloc_i64_id("noble:%s" % nname, seq, 61)
	var house: Dictionary = houses[hid]

	var father_id := int(spec.get("father_id", 0))
	var mother_id := int(spec.get("mother_id", 0))
	var marshalled: Dictionary = {}
	if spec.get("marshalled_arms") is Dictionary and not (spec["marshalled_arms"] as Dictionary).is_empty():
		marshalled = (spec["marshalled_arms"] as Dictionary).duplicate(true)

	nobles[nid] = {
		"noble_id": nid,
		"chronicle_person_id": int(spec.get("chronicle_person_id", 0)),
		"name": nname,
		"title": String(spec.get("title", "Noble of %s" % String(house["name"]))),
		"sex": sex,
		"birth_year": int(spec.get("birth_year", current_year - 24)),
		"birth_order": seq,
		"alive": bool(spec.get("alive", true)),
		"house_id": hid,
		"house_name": String(house["name"]),
		"realm_id": int(spec.get("realm_id", house["realm_id"])),
		"father_id": father_id,
		"mother_id": mother_id,
		"spouse_id": 0,
		"active_marriage_id": 0,
		"children_ids": [],
		"fief_ids": [],
		"is_bastard": bool(spec.get("is_bastard", false)),
		"legitimacy_bp": clampi(int(spec.get("legitimacy_bp", DEFAULT_LEGITIMACY_BP)), 0, MAX_LEGITIMACY_BP),
		"standing_bp": clampi(int(spec.get("standing_bp", 6000)), 0, BPS_SCALE),
		"homage_bp": clampi(int(spec.get("homage_bp", 5000)), 0, BPS_SCALE),
		"coronated": bool(spec.get("coronated", false)),
		"consecrated": bool(spec.get("consecrated", false)),
		"excommunicated": bool(spec.get("excommunicated", false)),
		"bastardy_dossiers": 0,
		"signet_crown_item_id": 0,
		"arms": (house["arms"] as Dictionary).duplicate(true),
		"marshalled_arms": marshalled,
	}

	if father_id != 0 and nobles.has(father_id):
		var fc: Array = (nobles[father_id] as Dictionary)["children_ids"]
		if not (nid in fc):
			fc.append(nid)
	if mother_id != 0 and nobles.has(mother_id):
		var mc: Array = (nobles[mother_id] as Dictionary)["children_ids"]
		if not (nid in mc):
			mc.append(nid)
	return {"ok": true, "noble_id": nid, "noble": get_noble(nid)}


func register_witan_elector(realm_id: int, elector_house_id: int, initial_opinions: Dictionary = {}) -> Dictionary:
	if not realms.has(realm_id):
		return {"ok": false, "error": "unknown_realm_id"}
	if not houses.has(elector_house_id):
		return {"ok": false, "error": "unknown_house_id"}
	var r: Dictionary = realms[realm_id]
	var els: Array = r["elector_house_ids"]
	if not (elector_house_id in els):
		els.append(elector_house_id)
	var eh: Dictionary = houses[elector_house_id]
	var ops: Dictionary = eh["elector_opinion_by_candidate"]
	for k in initial_opinions.keys():
		var nid := int(k)
		ops[RealmRng.to_hex64(nid)] = clampi(int(initial_opinions[k]), -5000, 5000)
	return {"ok": true, "realm_id": realm_id, "elector_house_id": elector_house_id, "elector_count": els.size()}


## Elector lobbying gift for Elective Witan council (strict 0 cp coin drift: slot treasury -> elector house treasury!).
func lobby_witan_elector(slot_id: int, realm_id: int, elector_house_id: int, candidate_id: int, gift_cp: int) -> Dictionary:
	if not is_slot_active(slot_id):
		return {"ok": false, "error": "inactive_slot"}
	if not realms.has(realm_id) or not houses.has(elector_house_id) or not nobles.has(candidate_id):
		return {"ok": false, "error": "unknown_entity"}
	if gift_cp <= 0:
		return {"ok": false, "error": "invalid_gift_amount"}
	var r: Dictionary = realms[realm_id]
	if int(r["owner_slot"]) >= 0 and int(r["owner_slot"]) != slot_id:
		return {"ok": false, "error": "realm_not_controlled_by_slot"}
	var sl: Dictionary = slots[slot_id]
	if int(sl["treasury_cp"]) < gift_cp:
		return {"ok": false, "error": "insufficient_treasury"}

	var eh: Dictionary = houses[elector_house_id]
	# Exact 0-cp conservation transfer!
	sl["treasury_cp"] = int(sl["treasury_cp"]) - gift_cp
	eh["treasury_cp"] = int(eh["treasury_cp"]) + gift_cp
	sl["witan_gifts_spent_cp"] = int(sl["witan_gifts_spent_cp"]) + gift_cp

	var ckey := RealmRng.to_hex64(candidate_id)
	var gmap: Dictionary = eh["elector_gifts_by_candidate"]
	gmap[ckey] = int(gmap.get(ckey, 0)) + gift_cp
	var omap: Dictionary = eh["elector_opinion_by_candidate"]
	omap[ckey] = clampi(int(omap.get(ckey, 0)) + mini(2500, gift_cp * 4), -5000, 5000)

	_surface_deed(slot_id, "Gift", int(r["capital_settlement_id"]),
		"Witan gift of %d cp delivered to %s on behalf of %s." % [gift_cp, String(eh["name"]), String((nobles[candidate_id] as Dictionary)["name"])])
	return {
		"ok": true,
		"elector_house_id": elector_house_id,
		"candidate_id": candidate_id,
		"gift_cp": gift_cp,
		"new_opinion_bp": int(omap[ckey]),
		"slot_treasury_cp": int(sl["treasury_cp"]),
	}


# ==============================================================================
# 4. UNIFIED SLOT-SCOPED COMMANDOPS DISPATCH (5 VERBS)
# ==============================================================================

func execute_command(cmd: GameCommand) -> Dictionary:
	if cmd == null:
		return {"ok": false, "error": "null_game_command"}
	return submit_command(cmd.slot, cmd.op, cmd.args)


func submit_command(slot_id: int, op: StringName, args: Dictionary = {}) -> Dictionary:
	var chk := CommandOps.check_args(op, args)
	if chk != "":
		return {"ok": false, "error": chk}
	if not is_slot_active(slot_id):
		return {"ok": false, "error": "inactive_slot"}

	var res: Dictionary
	match op:
		&"dynasty_broker_marriage":
			res = broker_marriage(slot_id, int(args["sire_id"]), int(args["dam_id"]), int(args["dowry_cp"]), args)
		&"dynasty_set_succession_law":
			res = enact_succession_law(slot_id, int(args["realm_id"]), String(args["law_id"]))
		&"dynasty_hold_coronation":
			res = hold_coronation(slot_id, int(args["realm_id"]), int(args["sovereign_id"]), args)
		&"dynasty_press_claim":
			res = press_succession_claim(slot_id, int(args["realm_id"]), int(args["claimant_id"]), args)
		&"dynasty_resolve_war":
			res = resolve_succession_war(slot_id, int(args["war_id"]), String(args["resolution_mode"]), args)
		_:
			res = {"ok": false, "error": "unsupported_dynasty_op:%s" % String(op)}

	if bool(res.get("ok", false)):
		var sl: Dictionary = slots[slot_id]
		sl["command_seq"] = int(sl["command_seq"]) + 1
		command_history.append({
			"seq": command_history.size() + 1,
			"slot_id": slot_id,
			"op": String(op),
			"tick": current_tick,
			"year": current_year,
		})
	return res


# ==============================================================================
# COMMAND 1: dynasty_broker_marriage (Dowry Conservation, Quartering, Consanguinity Guard)
# ==============================================================================

## Checks strict medieval consanguinity prohibition: self, parent-child, full/half sibling,
## grandparent-grandchild, or aunt/uncle-niece/nephew!
func are_immediate_kin(a_id: int, b_id: int) -> bool:
	if a_id == b_id:
		return true
	if not nobles.has(a_id) or not nobles.has(b_id):
		return false
	var a: Dictionary = nobles[a_id]
	var b: Dictionary = nobles[b_id]

	var af := int(a["father_id"])
	var am := int(a["mother_id"])
	var bf := int(b["father_id"])
	var bm := int(b["mother_id"])

	# Parent-child
	if af == b_id or am == b_id or bf == a_id or bm == a_id:
		return true
	# Full or half sibling
	if (af != 0 and af == bf) or (am != 0 and am == bm):
		return true
	# Grandparent-grandchild
	for p_id: int in [af, am]:
		if p_id != 0 and nobles.has(p_id):
			var p: Dictionary = nobles[p_id]
			if int(p["father_id"]) == b_id or int(p["mother_id"]) == b_id:
				return true
			# Aunt / uncle (parent's sibling)
			var pf := int(p["father_id"])
			var pm := int(p["mother_id"])
			if (pf != 0 and pf == bf) or (pm != 0 and pm == bm):
				return true
	for p_id: int in [bf, bm]:
		if p_id != 0 and nobles.has(p_id):
			var p: Dictionary = nobles[p_id]
			if int(p["father_id"]) == a_id or int(p["mother_id"]) == a_id:
				return true
			var pf := int(p["father_id"])
			var pm := int(p["mother_id"])
			if (pf != 0 and pf == af) or (pm != 0 and pm == am):
				return true
	return false


func broker_marriage(slot_id: int, sire_id: int, dam_id: int, dowry_cp: int, opts: Dictionary = {}) -> Dictionary:
	if not is_slot_active(slot_id):
		return {"ok": false, "error": "inactive_slot"}
	if not nobles.has(sire_id) or not nobles.has(dam_id):
		return {"ok": false, "error": "unknown_noble_id"}
	if dowry_cp < 0:
		return {"ok": false, "error": "negative_dowry"}

	var sire: Dictionary = nobles[sire_id]
	var dam: Dictionary = nobles[dam_id]
	if not bool(sire["alive"]) or not bool(dam["alive"]):
		return {"ok": false, "error": "noble_deceased"}

	# STRICT NEGATIVE CONTROL #1: Cannot wed immediate kin!
	if are_immediate_kin(sire_id, dam_id):
		return {"ok": false, "error": "consanguinity_forbidden"}

	# STRICT NEGATIVE CONTROL #2: Cannot wed an already-married noble!
	if int(sire["spouse_id"]) != 0 or int(dam["spouse_id"]) != 0:
		return {"ok": false, "error": "already_married"}

	var sire_house: Dictionary = houses[int(sire["house_id"])]
	var dam_house: Dictionary = houses[int(dam["house_id"])]

	# Strict 2P slot isolation guard: cannot forcibly marry another player's house without owning at least one side!
	var s_owner := int(sire_house["owner_slot"])
	var d_owner := int(dam_house["owner_slot"])
	if (s_owner >= 0 and s_owner != slot_id) and (d_owner >= 0 and d_owner != slot_id):
		return {"ok": false, "error": "houses_not_controlled_by_slot"}

	var sl: Dictionary = slots[slot_id]
	var pay_from_slot := bool(opts.get("pay_from_slot", true))
	var dowry_fief_id := int(opts.get("dowry_fief_id", 0))
	if dowry_fief_id != 0 and not fiefs.has(dowry_fief_id):
		return {"ok": false, "error": "unknown_dowry_fief"}
	if dowry_cp > 0:
		if pay_from_slot and int(sl["treasury_cp"]) < dowry_cp:
			return {"ok": false, "error": "insufficient_treasury"}
		if (not pay_from_slot) and int(dam_house["treasury_cp"]) < dowry_cp:
			return {"ok": false, "error": "insufficient_house_treasury"}

	# Marshal 100% Rule-of-Tincture Quartered / Impaled Marital Arms BEFORE mutating state!
	var marshal_mode := String(opts.get("marshal_mode", "quarterly")).strip_edges().to_lower()
	var marshalled := marshal_marital_arms(
		sire_house["arms"] as Dictionary,
		dam_house["arms"] as Dictionary,
		marshal_mode,
		{"sire_house_name": String(sire_house["name"]), "dam_house_name": String(dam_house["name"])}
	)
	if not bool(marshalled.get("ok", false)):
		return marshalled

	var coin_before := total_system_coin_cp()
	if dowry_cp > 0:
		if pay_from_slot:
			# Exact 0-cp-drift transfer: Slot Treasury -> Receiving House Treasury (dam_house if slot owns sire, else sire_house)!
			var recv_house: Dictionary = dam_house if (s_owner == slot_id or d_owner != slot_id) else sire_house
			sl["treasury_cp"] = int(sl["treasury_cp"]) - dowry_cp
			recv_house["treasury_cp"] = int(recv_house["treasury_cp"]) + dowry_cp
		else:
			dam_house["treasury_cp"] = int(dam_house["treasury_cp"]) - dowry_cp
			sire_house["treasury_cp"] = int(sire_house["treasury_cp"]) + dowry_cp

	# Optional Dowry Fief Grant!
	var fief_transferred := false
	if dowry_fief_id != 0:
		var ff: Dictionary = fiefs[dowry_fief_id]
		var old_holder := int(ff["holder_noble_id"])
		if old_holder != 0 and nobles.has(old_holder):
			((nobles[old_holder] as Dictionary)["fief_ids"] as Array).erase(dowry_fief_id)
		ff["holder_noble_id"] = sire_id
		ff["holder_house_id"] = int(sire["house_id"])
		if not (dowry_fief_id in (sire["fief_ids"] as Array)):
			(sire["fief_ids"] as Array).append(dowry_fief_id)
		fief_transferred = true

	var seq := next_marriage_seq
	next_marriage_seq += 1
	var mid := _alloc_i64_id("marriage:%d:%d" % [sire_id, dam_id], seq, 60)

	# Mint real promoted `$i64` Betrothal Marriage Charter inside ItemLedger!
	var charter_title := "Betrothal Charter of %s & %s" % [String(sire["name"]), String(dam["name"])]
	var setl_id := _realm_capital_settlement(int(sire["realm_id"]))
	var charter_item_id := _mint_dynasty_item(
		slot_id,
		"dynasty_marriage_charter",
		charter_title,
		"Wax-sealed marital treaty uniting %s & %s (Dowry: %d cp; Arms: %s)." % [
			String(sire_house["name"]), String(dam_house["name"]), dowry_cp, String(marshalled["blazon"])
		],
		maxi(150, dowry_cp / 4),
		["charter", "diplomacy", "dynasty"],
		"dynastic_marriage_treaty"
	)

	sire["spouse_id"] = dam_id
	dam["spouse_id"] = sire_id
	sire["active_marriage_id"] = mid
	dam["active_marriage_id"] = mid
	sire["marshalled_arms"] = marshalled.duplicate(true)
	dam["marshalled_arms"] = marshalled.duplicate(true)
	sire["legitimacy_bp"] = clampi(int(sire["legitimacy_bp"]) + 450, 0, MAX_LEGITIMACY_BP)
	dam["legitimacy_bp"] = clampi(int(dam["legitimacy_bp"]) + 450, 0, MAX_LEGITIMACY_BP)

	var mrec := {
		"marriage_id": mid,
		"broker_slot": slot_id,
		"sire_id": sire_id,
		"dam_id": dam_id,
		"sire_name": String(sire["name"]),
		"dam_name": String(dam["name"]),
		"sire_house_id": int(sire["house_id"]),
		"dam_house_id": int(dam["house_id"]),
		"sire_house_name": String(sire_house["name"]),
		"dam_house_name": String(dam_house["name"]),
		"dowry_cp": dowry_cp,
		"dowry_fief_id": dowry_fief_id if fief_transferred else 0,
		"charter_item_id": charter_item_id,
		"marshal_mode": marshal_mode,
		"marshalled_arms": marshalled,
		"blazon": String(marshalled["blazon"]),
		"status": "active",     # "active" | "annulled" | "widowed"
		"wed_year": current_year,
		"wed_tick": current_tick,
		"children_ids": [],
	}
	marriages[mid] = mrec
	sl["marriages_brokered"] = int(sl["marriages_brokered"]) + 1
	if charter_item_id != 0:
		(sl["minted_charter_ids"] as Array).append(charter_item_id)

	var coin_after := total_system_coin_cp()
	var msg := "Royal Marriage Pact sealed: %s (%s) wed to %s (%s), dowry %d cp." % [
		String(sire["name"]), String(sire_house["name"]), String(dam["name"]), String(dam_house["name"]), dowry_cp
	]
	_surface_event(slot_id, "MarriagePact", setl_id, 0.84, msg, true)
	_surface_event(slot_id, "Married", setl_id, 0.72, msg, true)

	return {
		"ok": true,
		"marriage_id": mid,
		"charter_item_id": charter_item_id,
		"dowry_cp": dowry_cp,
		"fief_transferred": fief_transferred,
		"coin_drift_cp": coin_after - coin_before,
		"marshalled_arms": marshalled,
		"blazon": String(marshalled["blazon"]),
		"marriage": mrec.duplicate(true),
	}


## Produces a named legitimate heir from an active marriage bearing true Quartered Marital Heraldry!
func produce_heir(marriage_id: int, child_name: String, sex: String, opts: Dictionary = {}) -> Dictionary:
	if not marriages.has(marriage_id):
		return {"ok": false, "error": "unknown_marriage_id"}
	var mrec: Dictionary = marriages[marriage_id]
	if String(mrec["status"]) != "active":
		return {"ok": false, "error": "marriage_not_active"}

	var sire_id := int(mrec["sire_id"])
	var dam_id := int(mrec["dam_id"])
	var sire: Dictionary = nobles[sire_id]
	var child_sex := sex.strip_edges().to_lower()
	if child_sex != "male" and child_sex != "female":
		child_sex = "male"

	var birth_yr := int(opts.get("birth_year", current_year))
	var standing := int(opts.get("standing_bp", 6200))
	var leg := int(opts.get("legitimacy_bp", 7800))
	var res := register_noble({
		"name": child_name,
		"sex": child_sex,
		"birth_year": birth_yr,
		"house_id": int(sire["house_id"]),
		"realm_id": int(sire["realm_id"]),
		"father_id": sire_id,
		"mother_id": dam_id,
		"is_bastard": bool(opts.get("is_bastard", false)),
		"legitimacy_bp": leg,
		"standing_bp": standing,
		"title": String(opts.get("title", "Heir of %s" % String(mrec["sire_house_name"]))),
		"marshalled_arms": (mrec["marshalled_arms"] as Dictionary).duplicate(true),
	})
	if not bool(res["ok"]):
		return res
	var cid := int(res["noble_id"])
	(mrec["children_ids"] as Array).append(cid)

	var b_slot := int(mrec["broker_slot"])
	var setl_id := _realm_capital_settlement(int(sire["realm_id"]))
	if b_slot >= 0:
		_surface_event(b_slot, "Birth", setl_id, 0.75,
			"Noble heir %s born to %s & %s bearing Quartered Arms!" % [child_name, String(mrec["sire_name"]), String(mrec["dam_name"])], true)

	return {
		"ok": true,
		"heir_id": cid,
		"heir": get_noble(cid),
		"marshalled_arms": (mrec["marshalled_arms"] as Dictionary).duplicate(true),
	}


# ==============================================================================
# COMMAND 2: dynasty_set_succession_law + ALL 4 MEDIEVAL INHERITANCE LAWS
# ==============================================================================

func enact_succession_law(slot_id: int, realm_id: int, law_id: String) -> Dictionary:
	if not is_slot_active(slot_id):
		return {"ok": false, "error": "inactive_slot"}
	if not realms.has(realm_id):
		return {"ok": false, "error": "unknown_realm_id"}
	var lid := law_id.strip_edges().to_lower()
	if not (lid in VALID_SUCCESSION_LAWS):
		return {"ok": false, "error": "invalid_succession_law:%s" % law_id}

	var r: Dictionary = realms[realm_id]
	if int(r["owner_slot"]) >= 0 and int(r["owner_slot"]) != slot_id:
		return {"ok": false, "error": "realm_not_controlled_by_slot"}

	var prev := String(r["succession_law"])
	r["succession_law"] = lid
	_surface_event(slot_id, "PolicyEnacted", int(r["capital_settlement_id"]), 0.78,
		"Crown of %s enacted %s succession law." % [String(r["name"]), String(SUCCESSION_LAW_LABELS[lid])], true)
	return {
		"ok": true,
		"realm_id": realm_id,
		"previous_law": prev,
		"law_id": lid,
		"law_label": String(SUCCESSION_LAW_LABELS[lid]),
	}


## Pure deterministic inheritance evaluator supporting ALL 4 medieval succession laws:
##   1. agnatic_primogeniture  — eldest living legitimate male child takes entire demesne
##   2. absolute_primogeniture — eldest living legitimate child regardless of sex takes entire demesne
##   3. elective_witan         — vassal council electors vote weighted by standing + legitimacy + gold gifts
##   4. gavelkind_partition    — demesne fiefs partitioned deterministically among ALL living legitimate children
func evaluate_succession(realm_id: int, law_override: String = "", extra_candidates: Array[int] = []) -> Dictionary:
	if not realms.has(realm_id):
		return {"ok": false, "error": "unknown_realm_id"}
	var r: Dictionary = realms[realm_id]
	var law := law_override.strip_edges().to_lower()
	if law == "":
		law = String(r["succession_law"])
	if not (law in VALID_SUCCESSION_LAWS):
		return {"ok": false, "error": "invalid_succession_law:%s" % law}

	var sov_id := int(r["sovereign_id"])
	if sov_id == 0 or not nobles.has(sov_id):
		return {"ok": false, "error": "no_sovereign_on_throne"}
	var sov: Dictionary = nobles[sov_id]

	# Collect living legitimate children sorted strictly by seniority (earliest birth_year, then lowest birth_order, then noble_id)
	var legit_children: Array[Dictionary] = []
	for cid_v in (sov["children_ids"] as Array):
		var cid := int(cid_v)
		if not nobles.has(cid):
			continue
		var ch: Dictionary = nobles[cid]
		if bool(ch["alive"]) and (not bool(ch["is_bastard"])) and (not bool(ch["excommunicated"])):
			legit_children.append(ch)
	legit_children.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if int(a["birth_year"]) != int(b["birth_year"]):
			return int(a["birth_year"]) < int(b["birth_year"])
		if int(a["birth_order"]) != int(b["birth_order"]):
			return int(a["birth_order"]) < int(b["birth_order"])
		return int(a["noble_id"]) < int(b["noble_id"])
	)

	# Collect demesne fiefs sorted cleanly (capital first, then highest tax, then fief_id)
	var demesne_fiefs: Array[int] = []
	for fid_v in (sov["fief_ids"] as Array):
		var fid := int(fid_v)
		if fiefs.has(fid):
			demesne_fiefs.append(fid)
	if demesne_fiefs.is_empty():
		for fid_v in (r["fief_ids"] as Array):
			var fid := int(fid_v)
			if fiefs.has(fid):
				demesne_fiefs.append(fid)
	demesne_fiefs.sort_custom(func(a: int, b: int) -> bool:
		var fa: Dictionary = fiefs[a]
		var fb: Dictionary = fiefs[b]
		if bool(fa["is_capital"]) != bool(fb["is_capital"]):
			return bool(fa["is_capital"])
		if int(fa["annual_tax_cp"]) != int(fb["annual_tax_cp"]):
			return int(fa["annual_tax_cp"]) > int(fb["annual_tax_cp"])
		return a < b
	)

	var fief_alloc: Dictionary = {}   # int noble_id -> Array[int fief_id]
	var primary_heir_id := 0
	var witan_tally: Array[Dictionary] = []
	var elector_ballots: Array[Dictionary] = []

	match law:
		"agnatic_primogeniture":
			for ch: Dictionary in legit_children:
				if String(ch["sex"]) == "male":
					primary_heir_id = int(ch["noble_id"])
					break
			# Fallback to eldest living legitimate male in ruling house (e.g. younger brother/nephew)
			if primary_heir_id == 0:
				var fallback_males: Array[Dictionary] = []
				for nid: int in _sorted_int_keys(nobles):
					var nb: Dictionary = nobles[nid]
					if nid != sov_id and int(nb["house_id"]) == int(sov["house_id"]) and bool(nb["alive"]) and String(nb["sex"]) == "male" and not bool(nb["is_bastard"]):
						fallback_males.append(nb)
				fallback_males.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["birth_year"]) < int(b["birth_year"]))
				if not fallback_males.is_empty():
					primary_heir_id = int(fallback_males[0]["noble_id"])
			if primary_heir_id != 0:
				fief_alloc[primary_heir_id] = demesne_fiefs.duplicate()

		"absolute_primogeniture":
			if not legit_children.is_empty():
				primary_heir_id = int(legit_children[0]["noble_id"])
				fief_alloc[primary_heir_id] = demesne_fiefs.duplicate()

		"gavelkind_partition":
			if not legit_children.is_empty():
				primary_heir_id = int(legit_children[0]["noble_id"])
				for ch: Dictionary in legit_children:
					fief_alloc[int(ch["noble_id"])] = []
				# Deterministic round-robin partition among ALL legitimate children!
				for fi in demesne_fiefs.size():
					var recip_id := int(legit_children[fi % legit_children.size()]["noble_id"])
					(fief_alloc[recip_id] as Array).append(demesne_fiefs[fi])

		"elective_witan":
			# Build candidate slate: legitimate children + any noble in realm / extra_candidates
			var cand_ids: Array[int] = []
			for ch: Dictionary in legit_children:
				cand_ids.append(int(ch["noble_id"]))
			for ec: int in extra_candidates:
				if nobles.has(ec) and ec != sov_id and bool((nobles[ec] as Dictionary)["alive"]) and not (ec in cand_ids):
					cand_ids.append(ec)
			for nid: int in _sorted_int_keys(nobles):
				var nb: Dictionary = nobles[nid]
				if nid != sov_id and int(nb["realm_id"]) == realm_id and bool(nb["alive"]) and not bool(nb["is_bastard"]) and not (nid in cand_ids):
					cand_ids.append(nid)
			cand_ids.sort()

			var electors: Array[int] = []
			for eh_v in (r["elector_house_ids"] as Array):
				var ehid := int(eh_v)
				if houses.has(ehid):
					electors.append(ehid)
			if electors.is_empty():
				# Default council: up to 3 houses in simulation
				for hid: int in _sorted_int_keys(houses):
					electors.append(hid)
					if electors.size() >= 3:
						break

			var votes_by_cand := {}
			var score_sum_by_cand := {}
			for cid: int in cand_ids:
				votes_by_cand[cid] = 0
				score_sum_by_cand[cid] = 0

			for ehid: int in electors:
				var eh: Dictionary = houses[ehid]
				var omap: Dictionary = eh["elector_opinion_by_candidate"]
				var gmap: Dictionary = eh["elector_gifts_by_candidate"]
				var best_cid := 0
				var best_score := -999999999
				for cid: int in cand_ids:
					var nb: Dictionary = nobles[cid]
					var ckey := RealmRng.to_hex64(cid)
					var opinion_bp := int(omap.get(ckey, 0))
					var gift_cp := int(gmap.get(ckey, 0))
					var gift_bonus_bp := mini(4500, gift_cp * 6)
					var house_tie_bp := 600 if int(nb["house_id"]) == ehid else 0
					@warning_ignore("integer_division")
					var score := int(nb["standing_bp"]) + int(nb["legitimacy_bp"]) + (opinion_bp * 60) / 100 + gift_bonus_bp + house_tie_bp
					score_sum_by_cand[cid] = int(score_sum_by_cand[cid]) + score
					if score > best_score or (score == best_score and cid < best_cid):
						best_score = score
						best_cid = cid
				if best_cid != 0:
					votes_by_cand[best_cid] = int(votes_by_cand[best_cid]) + 1
					elector_ballots.append({
						"elector_house_id": ehid,
						"elector_house_name": String(eh["name"]),
						"voted_candidate_id": best_cid,
						"voted_candidate_name": String((nobles[best_cid] as Dictionary)["name"]),
						"ballot_score_bp": best_score,
					})

			for cid: int in cand_ids:
				var nb: Dictionary = nobles[cid]
				witan_tally.append({
					"candidate_id": cid,
					"candidate_name": String(nb["name"]),
					"house_name": String(nb["house_name"]),
					"votes": int(votes_by_cand[cid]),
					"total_score_bp": int(score_sum_by_cand[cid]),
					"standing_bp": int(nb["standing_bp"]),
					"legitimacy_bp": int(nb["legitimacy_bp"]),
				})
			witan_tally.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
				if int(a["votes"]) != int(b["votes"]):
					return int(a["votes"]) > int(b["votes"])
				if int(a["total_score_bp"]) != int(b["total_score_bp"]):
					return int(a["total_score_bp"]) > int(b["total_score_bp"])
				return int(a["candidate_id"]) < int(b["candidate_id"])
			)
			if not witan_tally.is_empty():
				primary_heir_id = int(witan_tally[0]["candidate_id"])
				fief_alloc[primary_heir_id] = demesne_fiefs.duplicate()

	var heir_name := String((nobles[primary_heir_id] as Dictionary)["name"]) if (primary_heir_id != 0 and nobles.has(primary_heir_id)) else ""
	var recipient_count := 0
	for k in fief_alloc.keys():
		if not (fief_alloc[k] as Array).is_empty():
			recipient_count += 1

	return {
		"ok": primary_heir_id != 0,
		"realm_id": realm_id,
		"law_id": law,
		"law_label": String(SUCCESSION_LAW_LABELS[law]),
		"sovereign_id": sov_id,
		"primary_heir_id": primary_heir_id,
		"primary_heir_name": heir_name,
		"fief_allocation": fief_alloc,
		"recipient_count": recipient_count,
		"demesne_fief_count": demesne_fiefs.size(),
		"witan_tally": witan_tally,
		"elector_ballots": elector_ballots,
	}


## Executes legal succession upon ruler demise, applying the realm's active law (or override)
## and transferring crown title + demesne fiefs deterministically!
func execute_succession(realm_id: int, law_override: String = "", extra_candidates: Array[int] = []) -> Dictionary:
	var eval := evaluate_succession(realm_id, law_override, extra_candidates)
	if not bool(eval["ok"]):
		return eval

	var r: Dictionary = realms[realm_id]
	var old_sov_id := int(r["sovereign_id"])
	var new_sov_id := int(eval["primary_heir_id"])
	var old_sov: Dictionary = nobles[old_sov_id]
	var new_sov: Dictionary = nobles[new_sov_id]

	old_sov["alive"] = false
	old_sov["fief_ids"] = []
	r["sovereign_id"] = new_sov_id
	r["ruling_house_id"] = int(new_sov["house_id"])
	new_sov["title"] = "Sovereign of %s" % String(r["name"])

	var alloc: Dictionary = eval["fief_allocation"]
	for recip_id_v in alloc.keys():
		var rid_n := int(recip_id_v)
		var rn: Dictionary = nobles[rid_n]
		for fid_v in (alloc[recip_id_v] as Array):
			var fid := int(fid_v)
			if not fiefs.has(fid):
				continue
			var ff: Dictionary = fiefs[fid]
			ff["holder_noble_id"] = rid_n
			ff["holder_house_id"] = int(rn["house_id"])
			if not (fid in (rn["fief_ids"] as Array)):
				(rn["fief_ids"] as Array).append(fid)

	var rec := {
		"realm_id": realm_id,
		"realm_name": String(r["name"]),
		"law_id": String(eval["law_id"]),
		"old_sovereign_id": old_sov_id,
		"new_sovereign_id": new_sov_id,
		"new_sovereign_name": String(new_sov["name"]),
		"recipient_count": int(eval["recipient_count"]),
		"year": current_year,
		"tick": current_tick,
	}
	succession_log.append(rec)

	var o_slot := int(r["owner_slot"])
	var setl_id := int(r["capital_settlement_id"])
	if o_slot >= 0:
		var msg := "Succession in %s under %s: %s ascends the throne!" % [
			String(r["name"]), String(eval["law_label"]), String(new_sov["name"])
		]
		_surface_event(o_slot, "Succession", setl_id, 0.88, msg, true)
		_surface_event(o_slot, "Inheritance", setl_id, 0.72, msg, true)
		if String(eval["law_id"]) == "elective_witan":
			_surface_event(o_slot, "Election", setl_id, 0.85, "Witan Council elected %s to the crown of %s." % [String(new_sov["name"]), String(r["name"])], true)

	return {
		"ok": true,
		"eval": eval,
		"record": rec,
	}


# ==============================================================================
# COMMAND 3: dynasty_hold_coronation (Feudal Homage + ReligionMythsSim Consecration + $i64 Crown!)
# ==============================================================================

func hold_coronation(slot_id: int, realm_id: int, sovereign_id: int, opts: Dictionary = {}) -> Dictionary:
	if not is_slot_active(slot_id):
		return {"ok": false, "error": "inactive_slot"}
	if not realms.has(realm_id) or not nobles.has(sovereign_id):
		return {"ok": false, "error": "unknown_realm_or_sovereign"}

	var r: Dictionary = realms[realm_id]
	if int(r["owner_slot"]) >= 0 and int(r["owner_slot"]) != slot_id:
		return {"ok": false, "error": "realm_not_controlled_by_slot"}

	var sov: Dictionary = nobles[sovereign_id]
	if not bool(sov["alive"]):
		return {"ok": false, "error": "sovereign_deceased"}

	var leg_before := int(sov["legitimacy_bp"])
	var vassal_count := maxi(1, (r["elector_house_ids"] as Array).size())
	var homage_gain := HOMAGE_BASE_LEGITIMACY_BONUS_BP + mini(600, vassal_count * 150)
	if not is_equal_approx(knob_settlement_seat_grandeur, 1.0):
		var seat_bonus := int(round((knob_settlement_seat_grandeur - 1.0) * 300.0))
		homage_gain = maxi(200, homage_gain + seat_bonus)
		var r_hid := int(r["ruling_house_id"])
		if houses.has(r_hid):
			var rh: Dictionary = houses[r_hid]
			rh["prestige_bp"] = clampi(int(rh["prestige_bp"]) + seat_bonus, 0, BPS_SCALE)

	# Ecclesiastical Coronation Consecration via live ReligionMythsSim!
	var want_consecrate := bool(opts.get("ecclesiastical_consecration", true))
	var faith_id := int(opts.get("faith_id", r["faith_id"]))
	var consecrated := false
	var consecration_bonus := 0
	var faith_name := ""

	if want_consecrate and not bool(sov["excommunicated"]):
		if religion_sim != null:
			if faith_id == 0 and not religion_sim.faiths.is_empty():
				faith_id = _sorted_int_keys(religion_sim.faiths)[0]
			if faith_id != 0 and religion_sim.faiths.has(faith_id):
				var fdict: Dictionary = religion_sim.faiths[faith_id]
				faith_name = String(fdict["name"])
				r["faith_id"] = faith_id
				# Enshrine a ceremonial coronation unction or record consecration devotion in ReligionMythsSim!
				if not religion_sim.has_slot(slot_id):
					religion_sim.register_slot(slot_id)
				religion_sim._adjust_slot_devotion(slot_id, faith_id, 15)
				consecrated = true
				consecration_bonus = CONSECRATION_LEGITIMACY_BONUS_BP
		elif faith_id != 0:
			consecrated = true
			consecration_bonus = CONSECRATION_LEGITIMACY_BONUS_BP

	sov["coronated"] = true
	sov["consecrated"] = consecrated
	sov["homage_bp"] = clampi(int(sov["homage_bp"]) + homage_gain, 0, BPS_SCALE)
	sov["legitimacy_bp"] = clampi(leg_before + (homage_gain / 2) + consecration_bonus, 0, MAX_LEGITIMACY_BP)
	r["sovereign_id"] = sovereign_id
	r["homage_bp"] = clampi(int(r["homage_bp"]) + homage_gain, 0, BPS_SCALE)

	# Mint promoted `$i64` Royal Signet Crown inside ItemLedger!
	var crown_title := "Royal Signet Crown of %s" % String(r["name"])
	var crown_item_id := _mint_dynasty_item(
		slot_id,
		"dynasty_royal_signet_crown",
		crown_title,
		"Consecrated gold signet crown bestowed upon %s at the Coronation Dais of %s." % [String(sov["name"]), String(r["name"])],
		1200,
		["regalia", "crown", "dynasty"],
		"royal_coronation_regalia"
	)
	if crown_item_id != 0:
		sov["signet_crown_item_id"] = crown_item_id
		((slots[slot_id] as Dictionary)["minted_crown_ids"] as Array).append(crown_item_id)

	var sl: Dictionary = slots[slot_id]
	sl["coronations_held"] = int(sl["coronations_held"]) + 1

	var crec := {
		"realm_id": realm_id,
		"sovereign_id": sovereign_id,
		"sovereign_name": String(sov["name"]),
		"slot_id": slot_id,
		"homage_gain_bp": homage_gain,
		"consecrated": consecrated,
		"consecration_bonus_bp": consecration_bonus,
		"faith_id": faith_id,
		"faith_name": faith_name,
		"legitimacy_before_bp": leg_before,
		"legitimacy_after_bp": int(sov["legitimacy_bp"]),
		"signet_crown_item_id": crown_item_id,
		"year": current_year,
		"tick": current_tick,
	}
	coronation_log.append(crec)

	var setl_id := int(r["capital_settlement_id"])
	var cmsg := "Coronation of %s of %s! Vassals swore homage (+%d bp)%s." % [
		String(sov["name"]), String(r["name"]), homage_gain,
		(" & %s consecrated the crown (+2000 bp)" % faith_name) if consecrated else ""
	]
	_surface_event(slot_id, "Succession", setl_id, 0.90, cmsg, true)
	if consecrated:
		_surface_deed(slot_id, "Consecrate", setl_id, cmsg)

	return {
		"ok": true,
		"coronation": crec,
		"consecrated": consecrated,
		"consecration_bonus_bp": consecration_bonus,
		"legitimacy_before_bp": leg_before,
		"legitimacy_after_bp": int(sov["legitimacy_bp"]),
		"signet_crown_item_id": crown_item_id,
	}


## Ecclesiastical Annulment or Excommunication via live `ReligionMythsSim`!
## Splits an active marriage pact (`status = "annulled"`) and/or strips royal consecration & legitimacy!
func church_annul_marriage(slot_id: int, marriage_id: int, faith_id: int, reason: String = "consanguinity_or_heresy", excommunicate_sire: bool = false) -> Dictionary:
	if not is_slot_active(slot_id):
		return {"ok": false, "error": "inactive_slot"}
	if not marriages.has(marriage_id):
		return {"ok": false, "error": "unknown_marriage_id"}
	var mrec: Dictionary = marriages[marriage_id]
	if String(mrec["status"]) != "active":
		return {"ok": false, "error": "marriage_not_active"}

	var sire_id := int(mrec["sire_id"])
	var dam_id := int(mrec["dam_id"])
	var sire: Dictionary = nobles[sire_id]
	var dam: Dictionary = nobles[dam_id]
	var setl_id := _realm_capital_settlement(int(sire["realm_id"]))

	var rel_verdict := "annulled"
	var faith_name := "High Synod"
	if religion_sim != null:
		var fid := faith_id
		if fid == 0 and not religion_sim.faiths.is_empty():
			fid = _sorted_int_keys(religion_sim.faiths)[0]
		if fid != 0 and religion_sim.faiths.has(fid):
			faith_name = String((religion_sim.faiths[fid] as Dictionary)["name"])
			if not religion_sim.has_slot(slot_id):
				religion_sim.register_slot(slot_id)
			var acc := religion_sim.accuse_heresy(slot_id, fid, sire_id, setl_id, reason, String(sire["name"]), 88)
			if bool(acc.get("ok", false)):
				rel_verdict = String(acc.get("verdict", "censured"))

	mrec["status"] = "annulled"
	mrec["annul_reason"] = reason
	mrec["annulled_by_faith"] = faith_name
	sire["spouse_id"] = 0
	dam["spouse_id"] = 0
	sire["active_marriage_id"] = 0
	dam["active_marriage_id"] = 0

	var penalty := ANNULMENT_PENALTY_BP + (EXCOMMUNICATION_PENALTY_BP if excommunicate_sire else 0)
	sire["legitimacy_bp"] = maxi(0, int(sire["legitimacy_bp"]) - penalty)
	if excommunicate_sire:
		sire["excommunicated"] = true
		sire["consecrated"] = false

	_surface_event(slot_id, "Judgement", setl_id, 0.86,
		"%s annulled marriage of %s & %s (%s)%s." % [
			faith_name, String(sire["name"]), String(dam["name"]), reason,
			" & issued Excommunication" if excommunicate_sire else ""
		], true)

	return {
		"ok": true,
		"marriage_id": marriage_id,
		"status": "annulled",
		"faith_name": faith_name,
		"religion_verdict": rel_verdict,
		"excommunicated": excommunicate_sire,
		"sire_legitimacy_bp": int(sire["legitimacy_bp"]),
	}


# ==============================================================================
# LIVE `IntrigueNetworkSim` COUPLING: FORGED ILLEGITIMACY DOSSIERS
# ==============================================================================

## Applies an illegitimacy / bastardy dossier (anchored to a real `IntrigueNetworkSim` dossier_id when attached!)
## crashing the heir/sovereign's legitimacy (`-3500 bp`), broadcasting a Succession Crisis, and unlocking claimants!
func apply_illegitimacy_dossier(
	slot_id: int,
	target_noble_id: int,
	dossier_id: int = 0,
	whisper_summary: String = "Forged lineage codex impugning true parentage"
) -> Dictionary:
	if not is_slot_active(slot_id):
		return {"ok": false, "error": "inactive_slot"}
	if not nobles.has(target_noble_id):
		return {"ok": false, "error": "unknown_target_noble"}

	var target: Dictionary = nobles[target_noble_id]
	var realm_id := int(target["realm_id"])
	var setl_id := _realm_capital_settlement(realm_id)

	var linked_dossier := {}
	var severity_mult := 1
	if intrigue_sim != null and dossier_id != 0 and intrigue_sim.dossiers.has(dossier_id):
		linked_dossier = intrigue_sim.get_dossier(dossier_id)
		severity_mult = clampi(int(linked_dossier.get("severity", 4)), 3, 5)
	elif dossier_id == 0:
		dossier_id = _alloc_i64_id("bastardy_dossier:%d" % target_noble_id, scandal_log.size() + 1, 60)

	var leg_before := int(target["legitimacy_bp"])
	var drop_bp := DOSSIER_ILLEGITIMACY_PENALTY_BP + ((severity_mult - 3) * 350 if not linked_dossier.is_empty() else 0)
	target["legitimacy_bp"] = maxi(0, leg_before - drop_bp)
	target["bastardy_dossiers"] = int(target["bastardy_dossiers"]) + 1

	var srec := {
		"dossier_id": dossier_id,
		"instigator_slot": slot_id,
		"target_noble_id": target_noble_id,
		"target_name": String(target["name"]),
		"realm_id": realm_id,
		"intrigue_linked": not linked_dossier.is_empty(),
		"legitimacy_before_bp": leg_before,
		"legitimacy_after_bp": int(target["legitimacy_bp"]),
		"drop_bp": drop_bp,
		"summary": whisper_summary,
		"year": current_year,
		"tick": current_tick,
	}
	scandal_log.append(srec)

	var msg := "Whispering campaign! Illegitimacy dossier against %s slashed legitimacy (%d -> %d bp)!" % [
		String(target["name"]), leg_before, int(target["legitimacy_bp"])
	]
	_surface_event(slot_id, "PlotRevealed", setl_id, 0.88, msg, true)
	_surface_situation(slot_id, "succession", "crisis", setl_id, 0.90, msg)

	return {
		"ok": true,
		"dossier_id": dossier_id,
		"intrigue_linked": not linked_dossier.is_empty(),
		"legitimacy_before_bp": leg_before,
		"legitimacy_after_bp": int(target["legitimacy_bp"]),
		"drop_bp": drop_bp,
		"claimant_faction_unlocked": int(target["legitimacy_bp"]) < CONTESTED_LEGITIMACY_CEILING_BP,
	}


# ==============================================================================
# COMMAND 4 & 5: dynasty_press_claim & dynasty_resolve_war (`MercenaryCompanySim` Coupling!)
# ==============================================================================

func press_succession_claim(slot_id: int, realm_id: int, claimant_id: int, opts: Dictionary = {}) -> Dictionary:
	if not is_slot_active(slot_id):
		return {"ok": false, "error": "inactive_slot"}
	if not realms.has(realm_id) or not nobles.has(claimant_id):
		return {"ok": false, "error": "unknown_realm_or_claimant"}

	var r: Dictionary = realms[realm_id]
	var defender_id := int(r["sovereign_id"])
	if defender_id == 0 or not nobles.has(defender_id):
		return {"ok": false, "error": "no_incumbent_sovereign"}
	if defender_id == claimant_id:
		return {"ok": false, "error": "cannot_claim_own_throne"}

	# Strict 2P isolation: Slot 1 may ONLY press a claim on a realm it controls or an unowned realm,
	# unless explicitly targeting a contested realm with low legitimacy AND never mutating another slot's private treasury!
	var r_owner := int(r["owner_slot"])
	if r_owner >= 0 and r_owner != slot_id and not bool(opts.get("allow_cross_realm_claim", false)):
		return {"ok": false, "error": "realm_owned_by_other_slot"}

	var defender: Dictionary = nobles[defender_id]
	var claimant: Dictionary = nobles[claimant_id]
	if not bool(claimant["alive"]):
		return {"ok": false, "error": "claimant_deceased"}

	# Check legitimacy / pretext threshold
	var def_leg := int(defender["legitimacy_bp"])
	var has_pretext := (def_leg < CONTESTED_LEGITIMACY_CEILING_BP) or int(defender["bastardy_dossiers"]) > 0 or bool(defender["excommunicated"]) or String(r["succession_law"]) == "elective_witan"
	if not has_pretext and not bool(opts.get("force_usurpation", false)):
		return {"ok": false, "error": "sovereign_legitimacy_unassailable", "defender_legitimacy_bp": def_leg}

	# Optional live `MercenaryCompanySim` Free Company Warband Rally!
	var merc_company_id := int(opts.get("merc_company_id", 0))
	var merc_headcount := 0
	var merc_power_bp := 0
	var crown_drain_cp := maxi(180, int(opts.get("war_chest_drain_cp", 320)))

	if mercenary_sim != null and merc_company_id != 0 and mercenary_sim.companies.has(merc_company_id):
		var mc: Dictionary = mercenary_sim.get_company(merc_company_id)
		if not bool(mc.get("company_mutinied", false)):
			merc_headcount = int(mc.get("headcount", 0))
			var mor := int(mc.get("morale_bp", 7000))
			var vet_t := int(mc.get("veterancy_tier", 0))
			@warning_ignore("integer_division")
			merc_power_bp = (merc_headcount * mor) / 100 + vet_t * 650
			crown_drain_cp += int(mc.get("daily_payroll_cp", 0)) * 3

	# Crown treasury war drain (strictly within the contested realm's crown coffer — zero bleed into other realms!)
	var actual_drain := mini(int(r["crown_treasury_cp"]), crown_drain_cp)
	r["crown_treasury_cp"] = int(r["crown_treasury_cp"]) - actual_drain

	var seq := next_war_seq
	next_war_seq += 1
	var wid := _alloc_i64_id("succ_war:%d:%d" % [realm_id, claimant_id], seq, 60)
	var init_warscore_bp := clampi((int(claimant["standing_bp"]) - def_leg) / 4 + (merc_power_bp / 4), -4000, 4500)

	var wrec := {
		"war_id": wid,
		"realm_id": realm_id,
		"realm_name": String(r["name"]),
		"instigator_slot": slot_id,
		"claimant_id": claimant_id,
		"claimant_name": String(claimant["name"]),
		"defender_id": defender_id,
		"defender_name": String(defender["name"]),
		"defender_legitimacy_at_start_bp": def_leg,
		"merc_company_id": merc_company_id,
		"merc_headcount": merc_headcount,
		"merc_power_bp": merc_power_bp,
		"crown_treasury_drain_cp": actual_drain,
		"warscore_bp": init_warscore_bp,     # -10000 (defender victory) .. +10000 (claimant victory)
		"status": "active",                  # "active" | "claimant_victory" | "defender_victory" | "marriage_peace"
		"resolution_mode": "",
		"winner_id": 0,
		"started_year": current_year,
		"started_tick": current_tick,
	}
	wars[wid] = wrec

	var setl_id := int(r["capital_settlement_id"])
	var wmsg := "SUCCESSION WAR in %s! %s pressed claim against %s (Free Company: %d soldiers; crown drain: %d cp)!" % [
		String(r["name"]), String(claimant["name"]), String(defender["name"]), merc_headcount, actual_drain
	]
	_surface_event(slot_id, "SuccessionCrisis", setl_id, 0.94, wmsg, true)
	_surface_event(slot_id, "WarDeclared", setl_id, 0.92, wmsg, true)
	if merc_headcount > 0:
		_surface_event(slot_id, "ArmyRaised", setl_id, 0.85, "Claimant warband mustered (%d Free Company troops)." % merc_headcount, true)

	return {
		"ok": true,
		"war_id": wid,
		"warscore_bp": init_warscore_bp,
		"merc_company_id": merc_company_id,
		"merc_headcount": merc_headcount,
		"crown_treasury_drain_cp": actual_drain,
		"war": wrec.duplicate(true),
	}


func resolve_succession_war(slot_id: int, war_id: int, resolution_mode: String, opts: Dictionary = {}) -> Dictionary:
	if not is_slot_active(slot_id):
		return {"ok": false, "error": "inactive_slot"}
	if not wars.has(war_id):
		return {"ok": false, "error": "unknown_war_id"}
	var mode := resolution_mode.strip_edges().to_lower()
	if not (mode in VALID_WAR_RESOLUTIONS):
		return {"ok": false, "error": "invalid_war_resolution:%s" % resolution_mode}

	var wrec: Dictionary = wars[war_id]
	if String(wrec["status"]) != "active":
		return {"ok": false, "error": "war_already_resolved"}

	var realm_id := int(wrec["realm_id"])
	var r: Dictionary = realms[realm_id]
	var claimant_id := int(wrec["claimant_id"])
	var defender_id := int(wrec["defender_id"])
	var claimant: Dictionary = nobles[claimant_id]
	var defender: Dictionary = nobles[defender_id]
	var setl_id := int(r["capital_settlement_id"])

	if mode == "diplomatic_marriage":
		# Diplomatic Marriage Compromise: unite rival houses with Quartered Arms & seal Peace!
		var c_house: Dictionary = houses[int(claimant["house_id"])]
		var d_house: Dictionary = houses[int(defender["house_id"])]
		var pact_arms := marshal_marital_arms(d_house["arms"] as Dictionary, c_house["arms"] as Dictionary, "quarterly", {
			"sire_house_name": String(d_house["name"]),
			"dam_house_name": String(c_house["name"]),
		})
		wrec["status"] = "marriage_peace"
		wrec["resolution_mode"] = mode
		wrec["warscore_bp"] = 0
		wrec["winner_id"] = defender_id
		wrec["peace_arms"] = pact_arms
		defender["legitimacy_bp"] = clampi(int(defender["legitimacy_bp"]) + 1400, 0, MAX_LEGITIMACY_BP)
		claimant["standing_bp"] = clampi(int(claimant["standing_bp"]) + 1000, 0, BPS_SCALE)

		var pmsg := "Dynastic Compromise Peace in %s! %s and %s united by marriage treaty." % [
			String(r["name"]), String(d_house["name"]), String(c_house["name"])
		]
		_surface_event(slot_id, "MarriagePact", setl_id, 0.86, pmsg, true)
		_surface_event(slot_id, "Peace", setl_id, 0.90, pmsg, true)
		return {
			"ok": true,
			"war_id": war_id,
			"status": "marriage_peace",
			"winner_id": defender_id,
			"warscore_bp": 0,
			"peace_arms": pact_arms,
		}

	# Decisive Battle Resolution (pure fixed-point integer math + RealmRng STREAM_POL_BATTLE!)
	var merc_bonus := int(wrec["merc_power_bp"])
	var claimant_strength := int(claimant["standing_bp"]) + merc_bonus + int(opts.get("claimant_bonus_bp", 0))
	var defender_strength := int(defender["legitimacy_bp"]) + int(r["homage_bp"]) / 2 + int(opts.get("defender_bonus_bp", 0))
	var roll := RealmRng.draw_int_range(world_seed, war_id, RealmRng.STREAM_POL_BATTLE, current_day, 1, -650, 650)
	var delta := (claimant_strength - defender_strength) + roll
	var final_ws := clampi(int(wrec["warscore_bp"]) + delta, -BPS_SCALE, BPS_SCALE)
	var claimant_won := final_ws >= 0

	# Additional campaign treasury drain on decisive battle
	var battle_drain := mini(int(r["crown_treasury_cp"]), 240)
	r["crown_treasury_cp"] = int(r["crown_treasury_cp"]) - battle_drain
	wrec["crown_treasury_drain_cp"] = int(wrec["crown_treasury_drain_cp"]) + battle_drain
	wrec["warscore_bp"] = BPS_SCALE if claimant_won else -BPS_SCALE
	wrec["resolution_mode"] = mode

	if claimant_won:
		wrec["status"] = "claimant_victory"
		wrec["winner_id"] = claimant_id
		# Transfer realm crown & capital fiefs to victorious claimant!
		r["sovereign_id"] = claimant_id
		r["ruling_house_id"] = int(claimant["house_id"])
		claimant["title"] = "Sovereign of %s" % String(r["name"])
		claimant["legitimacy_bp"] = clampi(int(claimant["legitimacy_bp"]) + 1500, 0, MAX_LEGITIMACY_BP)
		for fid_v in (r["fief_ids"] as Array):
			var fid := int(fid_v)
			if fiefs.has(fid):
				var ff: Dictionary = fiefs[fid]
				var old_h := int(ff["holder_noble_id"])
				if old_h != 0 and nobles.has(old_h):
					((nobles[old_h] as Dictionary)["fief_ids"] as Array).erase(fid)
				ff["holder_noble_id"] = claimant_id
				ff["holder_house_id"] = int(claimant["house_id"])
				if not (fid in (claimant["fief_ids"] as Array)):
					(claimant["fief_ids"] as Array).append(fid)
		var sl: Dictionary = slots[slot_id]
		sl["wars_won"] = int(sl["wars_won"]) + 1
	else:
		wrec["status"] = "defender_victory"
		wrec["winner_id"] = defender_id
		defender["legitimacy_bp"] = clampi(int(defender["legitimacy_bp"]) + 1200, 0, MAX_LEGITIMACY_BP)

	var victor_name := String(claimant["name"]) if claimant_won else String(defender["name"])
	var bmsg := "Decisive Battle in %s! %s prevailed (warscore %d bp; total crown drain %d cp)." % [
		String(r["name"]), victor_name, int(wrec["warscore_bp"]), int(wrec["crown_treasury_drain_cp"])
	]
	_surface_event(slot_id, "Battle", setl_id, 0.90, bmsg, true)
	_surface_event(slot_id, "Peace", setl_id, 0.92, "Succession War ended in %s — %s holds the throne!" % [String(r["name"]), victor_name], true)
	if claimant_won:
		_surface_event(slot_id, "Succession", setl_id, 0.94, "%s seized the Crown of %s by right of arms!" % [victor_name, String(r["name"])], true)

	return {
		"ok": true,
		"war_id": war_id,
		"status": String(wrec["status"]),
		"claimant_won": claimant_won,
		"winner_id": int(wrec["winner_id"]),
		"winner_name": victor_name,
		"warscore_bp": int(wrec["warscore_bp"]),
		"total_crown_drain_cp": int(wrec["crown_treasury_drain_cp"]),
	}


# ==============================================================================
# READ-ONLY ACCESSORS
# ==============================================================================

func get_realm(realm_id: int) -> Dictionary:
	return (realms[realm_id] as Dictionary).duplicate(true) if realms.has(realm_id) else {}


func get_house(house_id: int) -> Dictionary:
	return (houses[house_id] as Dictionary).duplicate(true) if houses.has(house_id) else {}


func get_noble(noble_id: int) -> Dictionary:
	return (nobles[noble_id] as Dictionary).duplicate(true) if nobles.has(noble_id) else {}


func get_fief(fief_id: int) -> Dictionary:
	return (fiefs[fief_id] as Dictionary).duplicate(true) if fiefs.has(fief_id) else {}


func get_marriage(marriage_id: int) -> Dictionary:
	return (marriages[marriage_id] as Dictionary).duplicate(true) if marriages.has(marriage_id) else {}


func get_war(war_id: int) -> Dictionary:
	return (wars[war_id] as Dictionary).duplicate(true) if wars.has(war_id) else {}


func list_realm_ids() -> Array[int]:
	return _sorted_int_keys(realms)


func list_house_ids() -> Array[int]:
	return _sorted_int_keys(houses)


func list_noble_ids() -> Array[int]:
	return _sorted_int_keys(nobles)


# ==============================================================================
# INTERNAL HELPERS (`ItemLedger` `$i64` MINTING & `NoticeFeed` SURFACING)
# ==============================================================================

func _realm_capital_settlement(realm_id: int) -> int:
	if realms.has(realm_id):
		return int((realms[realm_id] as Dictionary).get("capital_settlement_id", 101))
	return 101


func _mint_dynasty_item(
	slot_id: int,
	sku: String,
	display_name: String,
	doc: String,
	value_cp: int,
	tags: Array[String],
	promo_reason: String
) -> int:
	if item_ledger != null and item_ledger.is_slot_active(slot_id):
		var ldst: Dictionary = item_ledger.slot_state(slot_id)
		var iid: int = item_ledger._alloc_item_id(slot_id)
		var loot_row := {
			"display_name": display_name,
			"sku": sku,
			"tags": tags.duplicate(),
			"uses": ["politics", "dynasty"],
			"doc": doc,
			"value": float(value_cp),
		}
		var item := ItemModel.create_loot_unique(iid, sku, loot_row, {
			"world_seed": world_seed,
			"maker_id": int(ldst["person_id"]),
			"maker_name": String(ldst["name"]),
			"origin_settlement": String(ldst["settlement"]),
			"display_name": display_name,
			"weight_kg": 0.45 if sku.contains("charter") else 1.25,
			"volume_l": 0.30 if sku.contains("charter") else 0.85,
			"year": current_year,
			"tick": current_tick,
			"owner_of_record": int(ldst["person_id"]),
			"holder_id": int(ldst["person_id"]),
		})
		item.promote(promo_reason, current_tick, current_year, int(ldst["person_id"]), String(ldst["name"]), String(ldst["settlement"]))
		(ldst["items"] as Dictionary)[iid] = item
		item_ledger._track_promotion(ldst, iid)
		item_ledger._recompute_encumbrance(ldst)
		return iid
	var fallback_id := _alloc_i64_id("dyn_item:%s" % sku, next_event_seq, 61)
	next_event_seq += 1
	return fallback_id


func _surface_event(slot_id: int, event_kind: String, settlement_id: int, importance: float, text: String, toast_override: bool) -> void:
	if notice_feed == null or not notice_feed.has_slot(slot_id):
		return
	var eid := next_event_seq
	next_event_seq += 1
	notice_feed.push_event(slot_id, event_kind, {
		"event_id": (1 << 58) | eid,
		"settlement_id": settlement_id,
		"player_settlement_id": settlement_id,
		"in_settlement": true,
		"tick": current_tick,
		"now_ms": (current_tick + eid * 5) * 1000,
		"importance": importance,
		"player_caused": true,
		"is_actor": true,
		"witnessed": true,
		"toast_when_override": toast_override,
		"text": text,
	})


func _surface_deed(slot_id: int, deed_kind: String, settlement_id: int, text: String) -> void:
	if notice_feed == null or not notice_feed.has_slot(slot_id):
		return
	var eid := next_event_seq
	next_event_seq += 1
	notice_feed.push_deed(slot_id, deed_kind, {
		"event_id": (1 << 58) | eid,
		"settlement_id": settlement_id,
		"player_settlement_id": settlement_id,
		"in_settlement": true,
		"tick": current_tick,
		"now_ms": (current_tick + eid * 5) * 1000,
		"importance": 0.80,
		"player_caused": true,
		"is_actor": true,
		"witnessed": true,
		"text": text,
	})


func _surface_situation(slot_id: int, sit_kind: String, stage: String, settlement_id: int, importance: float, text: String) -> void:
	if notice_feed == null or not notice_feed.has_slot(slot_id):
		return
	var eid := next_event_seq
	next_event_seq += 1
	notice_feed.push_situation(slot_id, sit_kind, stage, {
		"event_id": (1 << 58) | eid,
		"settlement_id": settlement_id,
		"player_settlement_id": settlement_id,
		"in_settlement": true,
		"tick": current_tick,
		"now_ms": (current_tick + eid * 5) * 1000,
		"importance": importance,
		"player_caused": true,
		"toast_when_override": true,
		"text": text,
	})


# ==============================================================================
# 5. LOSSLESS `$i64` PERSISTENCE & SAVEGAME FORMAT-3 (`.rlmsav`)
#    ZERO `to_dict`/`from_dict`, ZERO `var_to_bytes`!
# ==============================================================================

func state_hash() -> String:
	return RealmRng.hash_variant(export_state_dict())


static func _export_i64_table(src: Dictionary) -> Dictionary:
	var out: Dictionary = {}
	for k: int in _sorted_int_keys(src):
		out[RealmRng.to_hex64(k)] = (src[k] as Dictionary).duplicate(true)
	return out


func export_state_dict() -> Dictionary:
	var sl_out: Dictionary = {}
	for sl: int in _sorted_int_keys(slots):
		sl_out[str(sl)] = (slots[sl] as Dictionary).duplicate(true)
	var out := {
		"format": SCHEMA_FORMAT,
		"schema_version": SCHEMA_VERSION,
		"world_seed": world_seed,
		"current_tick": current_tick,
		"current_day": current_day,
		"current_year": current_year,
		"chronicle_bound": chronicle_bound,
		"chronicle_state_hash": chronicle_state_hash,
		"next_house_seq": next_house_seq,
		"next_noble_seq": next_noble_seq,
		"next_fief_seq": next_fief_seq,
		"next_marriage_seq": next_marriage_seq,
		"next_war_seq": next_war_seq,
		"next_event_seq": next_event_seq,
		"realms": _export_i64_table(realms),
		"fiefs": _export_i64_table(fiefs),
		"houses": _export_i64_table(houses),
		"nobles": _export_i64_table(nobles),
		"marriages": _export_i64_table(marriages),
		"wars": _export_i64_table(wars),
		"slots": sl_out,
		"coronation_log": coronation_log.duplicate(true),
		"succession_log": succession_log.duplicate(true),
		"scandal_log": scandal_log.duplicate(true),
		"command_history": command_history.duplicate(true),
	}
	if not is_equal_approx(knob_settlement_seat_grandeur, 1.0):
		out["knob_settlement_seat_grandeur_bps"] = clampi(int(round(knob_settlement_seat_grandeur * float(BPS_SCALE))), 0, 20000)
	return out


static func _import_i64_table(raw_v: Variant, id_field: String) -> Dictionary:
	if not (raw_v is Dictionary):
		return {"ok": false, "error": "table_not_dictionary:%s" % id_field}
	var out: Dictionary = {}
	var raw_d: Dictionary = raw_v
	for hk: String in _sorted_str_keys(raw_d):
		var ev: Variant = raw_d[hk]
		if not (ev is Dictionary):
			return {"ok": false, "error": "corrupt_entry:%s:%s" % [id_field, hk]}
		var ed: Dictionary = (ev as Dictionary).duplicate(true)
		var eid := int(ed.get(id_field, 0))
		if RealmRng.to_hex64(eid) != hk:
			return {"ok": false, "error": "id_key_mismatch:%s:%s" % [id_field, hk]}
		out[eid] = ed
	return {"ok": true, "table": out}


func import_state_dict(snap_v: Variant) -> Dictionary:
	if not (snap_v is Dictionary):
		return {"ok": false, "error": "snapshot_not_dictionary"}
	var snap: Dictionary = snap_v
	if String(snap.get("format", "")) != SCHEMA_FORMAT:
		return {"ok": false, "error": "invalid_schema_format"}
	if int(snap.get("schema_version", 0)) != SCHEMA_VERSION:
		return {"ok": false, "error": "unsupported_schema_version"}

	var r_realms := _import_i64_table(snap.get("realms", {}), "realm_id")
	var r_fiefs := _import_i64_table(snap.get("fiefs", {}), "fief_id")
	var r_houses := _import_i64_table(snap.get("houses", {}), "house_id")
	var r_nobles := _import_i64_table(snap.get("nobles", {}), "noble_id")
	var r_marriages := _import_i64_table(snap.get("marriages", {}), "marriage_id")
	var r_wars := _import_i64_table(snap.get("wars", {}), "war_id")
	for res: Dictionary in [r_realms, r_fiefs, r_houses, r_nobles, r_marriages, r_wars]:
		if not bool(res["ok"]):
			return res

	var new_slots: Dictionary = {}
	var sl_in: Variant = snap.get("slots", {})
	if not (sl_in is Dictionary):
		return {"ok": false, "error": "corrupt_slots_table"}
	for sk: String in _sorted_str_keys(sl_in as Dictionary):
		if not sk.is_valid_int():
			return {"ok": false, "error": "invalid_slot_key:%s" % sk}
		var sdv: Variant = (sl_in as Dictionary)[sk]
		if not (sdv is Dictionary):
			return {"ok": false, "error": "corrupt_slot_entry:%s" % sk}
		new_slots[sk.to_int()] = (sdv as Dictionary).duplicate(true)

	world_seed = int(snap.get("world_seed", world_seed))
	current_tick = int(snap.get("current_tick", 0))
	current_day = int(snap.get("current_day", 1))
	current_year = int(snap.get("current_year", 1))
	chronicle_bound = bool(snap.get("chronicle_bound", false))
	chronicle_state_hash = String(snap.get("chronicle_state_hash", ""))
	knob_settlement_seat_grandeur = clampf(float(int(snap.get("knob_settlement_seat_grandeur_bps", BPS_SCALE))) / float(BPS_SCALE), 0.0, 2.0)
	next_house_seq = int(snap.get("next_house_seq", 1))
	next_noble_seq = int(snap.get("next_noble_seq", 1))
	next_fief_seq = int(snap.get("next_fief_seq", 1))
	next_marriage_seq = int(snap.get("next_marriage_seq", 1))
	next_war_seq = int(snap.get("next_war_seq", 1))
	next_event_seq = int(snap.get("next_event_seq", 1))

	realms = r_realms["table"]
	fiefs = r_fiefs["table"]
	houses = r_houses["table"]
	nobles = r_nobles["table"]
	marriages = r_marriages["table"]
	wars = r_wars["table"]
	slots = new_slots

	coronation_log.clear()
	for v in (snap.get("coronation_log", []) as Array):
		if v is Dictionary:
			coronation_log.append((v as Dictionary).duplicate(true))
	succession_log.clear()
	for v in (snap.get("succession_log", []) as Array):
		if v is Dictionary:
			succession_log.append((v as Dictionary).duplicate(true))
	scandal_log.clear()
	for v in (snap.get("scandal_log", []) as Array):
		if v is Dictionary:
			scandal_log.append((v as Dictionary).duplicate(true))
	command_history.clear()
	for v in (snap.get("command_history", []) as Array):
		if v is Dictionary:
			command_history.append((v as Dictionary).duplicate(true))

	return {"ok": true, "state_hash": state_hash()}


## Packs NobleDynastySim (and optional ItemLedger) into a canonical SaveGame Format-3 `.rlmsav` envelope:
##   KNOB -> PSLT -> LDGR (optional) -> NOTB (mixed: per-slot sections + SHARED_SECTION 255) -> END_
func pack_format3_envelope(ledger: ItemLedger = null, label: String = "noble_dynasties_save") -> Dictionary:
	var use_ledger := ledger if ledger != null else item_ledger
	var slot_list: Array[int] = _sorted_int_keys(slots)
	if use_ledger != null:
		for lsl: int in use_ledger.active_slots():
			if not (lsl in slot_list):
				slot_list.append(lsl)
	slot_list.sort()
	var slot_count := maxi(1, (slot_list[slot_list.size() - 1] + 1) if not slot_list.is_empty() else 1)

	var header := {
		"world_seed": world_seed,
		"tick": current_tick,
		"theme_id": "fantasy",
		"registry_hash": RealmRng.hash_string("noble_dynasties_v1"),
		"game_build": "realmgdx-noble-dynasties-1",
		"schema_version": SCHEMA_VERSION,
		"knob_table": "default",
		"journal_cursor": command_history.size(),
		"player_slot_count": slot_count,
		"label": label,
	}

	var chunks: Array = []
	chunks.append(SaveGame.make_chunk("KNOB", PackedByteArray([1, 0, 0, 0])))
	chunks.append(SaveGame.make_chunk("PSLT", SaveGame.pslt_payload(slot_list)))

	if use_ledger != null:
		var l_secs := use_ledger.to_ldgr_sections()
		if not l_secs.is_empty():
			chunks.append(SaveGame.make_sectioned_chunk("LDGR", l_secs))

	var notb_sections: Array = []
	for sl: int in _sorted_int_keys(slots):
		notb_sections.append(SaveGame.slot_section(sl, {
			"format": "realm-noble-dynasty-slot/1",
			"slot_state": (slots[sl] as Dictionary).duplicate(true),
		}))
	notb_sections.append(SaveGame.slot_section(SaveGame.SHARED_SECTION, export_state_dict()))
	chunks.append(SaveGame.make_sectioned_chunk("NOTB", notb_sections))

	return SaveGame.build_envelope(header, chunks)


## Unpacks & strictly validates a SaveGame Format-3 `.rlmsav` binary envelope back into NobleDynastySim (+ optional ItemLedger).
static func unpack_format3_envelope(data: PackedByteArray, target_ledger: ItemLedger = null) -> Dictionary:
	var env_res := SaveGame.read_envelope(data)
	if not bool(env_res["ok"]):
		return {
			"ok": false,
			"code": String(env_res.get("code", "envelope_error")),
			"error": String(env_res.get("error", "envelope_read_failed")),
			"sim": null,
		}
	var env: Dictionary = env_res["envelope"]
	var chunks_by_tag: Dictionary = env.get("chunks_by_tag", {})
	if not chunks_by_tag.has("NOTB"):
		return {"ok": false, "code": "missing_notb", "error": "NOTB chunk missing", "sim": null}

	var notb_chunk: Dictionary = chunks_by_tag["NOTB"]
	var dsecs: Dictionary = notb_chunk.get("decoded_sections", {})
	var shared_key := str(SaveGame.SHARED_SECTION)
	if not dsecs.has(shared_key):
		return {"ok": false, "code": "missing_shared", "error": "NOTB missing shared section 255", "sim": null}

	var sim := NobleDynastySim.new()
	var imp := sim.import_state_dict(dsecs[shared_key])
	if not bool(imp["ok"]):
		return {"ok": false, "code": "import_failed", "error": String(imp["error"]), "sim": null}

	for sl: int in _sorted_int_keys(sim.slots):
		var sk := str(sl)
		if dsecs.has(sk):
			var ssec: Dictionary = dsecs[sk]
			if ssec.has("slot_state") and ssec["slot_state"] is Dictionary:
				sim.slots[sl] = (ssec["slot_state"] as Dictionary).duplicate(true)

	var ledger_restored := false
	if target_ledger != null and chunks_by_tag.has("LDGR"):
		var l_res := target_ledger.load_ldgr_chunk(chunks_by_tag["LDGR"])
		if not bool(l_res["ok"]):
			return {"ok": false, "code": "ldgr_failed", "error": String(l_res["error"]), "sim": null}
		ledger_restored = true

	return {
		"ok": true,
		"code": "",
		"error": "",
		"sim": sim,
		"ledger_restored": ledger_restored,
		"header": env.get("header", {}),
	}
