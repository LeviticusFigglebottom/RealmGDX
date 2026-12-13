class_name MonasticAbbeySim
extends RefCounted
## Pure Fixed-Point Integer Engine for Monastic Abbeys, Pilgrimage Roads, Illuminated Reliquaries,
## Hospitalier Infirmaries, Abbey Brewhouses & 40-Day Sanctuary Asylum Law (`game/world/monasteries/`).
##
## Features:
##   - 3 Monastic Orders & Live Chronicle Anchoring:
##       * `silver_cloister`  — Order of the Silver Cloister (Hospitaliers & Infirmarians)
##       * `golden_skep`      — Brethren of the Golden Skep (Trappist Brewers & Apiarists)
##       * `true_reliquary`   — Wardens of the True Reliquary (Scholars, Reliquary Keepers & Pilgrims)
##     Anchored directly to live C++ `Chronicle` sacred abbey towns, pilgrim road hubs & bishoprics
##     with Rule-of-Tincture `HeraldryGenerator` abbey arms and connected Pilgrimage Roads.
##   - Reliquary Authentication, 3x Pilgrimage Boom vs Forged Relic Scandal:
##       * Enshrining an authenticated promoted `$i64` `ItemLedger` Saint's Relic (bridged to
##         `ExcavationSim` & `ReligionMythsSim`) multiplies pilgrim arrivals 3x (`30000 bp`),
##         surging alms (`0 cp` drift!) and regional tavern spillover + `NoticeFeed` feast notices.
##       * Enshrining a Forged Fraudulent Relic briefly lifts alms UNTIL Inquisitorial Audit ->
##         `relic_fraud_exposed` scandal + Papal/High-Cleric Interdict via `ReligionMythsSim` +
##         85% pilgrim collapse (`1500 bp`)!
##   - Cloister Physic Garden, Hospitalier Infirmary & Abbey Brewhouse:
##       * Cultivates & harvests medicinal herbs through live `HerbalismSim` + `WeatherClimateSim`.
##       * Performs Hospitalier Infirmary triage curing live `FullNeedsDiseaseSim` plague/fever/pox
##         on both player slots and Chronicle plague-stricken peasant wards for Piety & goodwill.
##       * Ferments & ages Trappist monastic ale & honeycomb mead via live `CulinaryBrewingSim` +
##         `ItemLedger` for pilgrim hospitality & cellar trade.
##   - 40-Day Right of Sanctuary Asylum Law (`TrialSim`):
##       * Wanted fugitive claims Sanctuary inside the Abbey nave (`sanctuary_granted`, 40-day clock,
##         Watch arrest blocked while sheltered inside!).
##       * Fugitive may settle via Penance Redemption (`bounty -> 0`, penance alms paid, `0 cp` drift)
##         or Abjuration of the Realm; committing violence inside Sanctuary immediately triggers
##         `sanctuary_violated`, revoking asylum, imposing Excommunication & unblocking Watch arrest!
##   - 5 Slot-Scoped `CommandOps` & Strict 2P Co-op Isolation:
##       * `abbey_endow_and_cultivate`, `abbey_enshrine_relic`, `abbey_audit_reliquary`,
##         `abbey_infirmary_triage`, `abbey_sanctuary_action`.
##       * Lossless `$i64` `export_state_dict()` / `import_state_dict()` + Format-3 `.rlmsav` round-trip.
##
## Strictly MULTIPLAYER_READY: ZERO player singletons, ZERO raw RNG, ZERO raw keys, ZERO `var_to_bytes`.

const SCHEMA_FORMAT := "realm-monastic-abbeys/1"
const SCHEMA_VERSION := 1

const TICKS_PER_HOUR := 60
const TICKS_PER_DAY := 1440
const DAYS_PER_SEASON := 90
const DAYS_PER_YEAR := 360
const BPS_SCALE := 10000
const MAX_SLOT := 254

# 64-bit ID domain tags (> 2^53 - 1, strictly positive int64 -> exercises lossless $i64 JSON encoding!)
const ABBEY_ID_TAG := 0x41 << 56
const RELIC_ID_TAG := 0x42 << 56
const CASK_REC_TAG := 0x43 << 56
const TRIAGE_ID_TAG := 0x44 << 56
const SANCTUARY_ID_TAG := 0x45 << 56
const AUDIT_ID_TAG := 0x46 << 56

# Pure fixed-point gameplay parameters (cp copper pence, bp basis points)
const ENDOW_GARDEN_COST_CP := 180
const BREW_SUPPLIES_COST_CP := 65
const FORGE_RELIC_COST_CP := 90
const AUTH_RELIC_CONSECRATE_CP := 120
const PENANCE_ABBEY_TITHE_CP := 45
const SANCTUARY_MAX_DAYS := 40

const BASE_PILGRIM_MULT_BP := 10000          # 1.00x baseline
const AUTHENTIC_RELIC_MULT_BP := 30000       # 3.00x pilgrimage boom for authentic Saint's Relic!
const FORGED_RELIC_TEMP_MULT_BP := 18000     # 1.80x deceptive short-term boom before audit
const INTERDICT_COLLAPSE_MULT_BP := 1500     # 0.15x catastrophic pilgrim collapse under Interdict!
const FEAST_SEASON_BONUS_BP := 5000          # +50% Feast-Day Pilgrimage Season surge
const BREWHOUSE_HOSPITALITY_BONUS_BP := 2500 # +25% Trappist ale/mead pilgrim hospitality boost
const ALMS_PER_PILGRIM_CP := 4               # 4 cp average alms offering per arriving pilgrim
const PATRON_ALMS_SHARE_BP := 2500           # 25% of alms allocated to Patron Steward stipend (75% abbey treasury)
const TAVERN_SPILLOVER_PER_PILGRIM_CP := 3   # 3 cp regional tavern/inn trade boost per pilgrim

const SEASONS: Array[String] = ["Spring", "Summer", "Autumn", "Winter"]

const FEAST_CALENDAR := {
	"Spring": {"id": "feast_st_aurelian",  "name": "Feast of St. Aurelian",        "bonus_bp": FEAST_SEASON_BONUS_BP},
	"Summer": {"id": "midsummer_octave",   "name": "Midsummer Reliquary Octave",   "bonus_bp": FEAST_SEASON_BONUS_BP},
	"Autumn": {"id": "harvest_skep_feast", "name": "Harvest Honey & Ale Feast",    "bonus_bp": FEAST_SEASON_BONUS_BP},
	"Winter": {"id": "vigil_of_lanterns",  "name": "Winter Vigil of the Lanterns", "bonus_bp": 3000},
}

const MONASTIC_ORDERS := {
	"silver_cloister": {
		"order_id": "silver_cloister",
		"name": "Order of the Silver Cloister",
		"vocation": "Hospitaliers & Infirmarians",
		"diorama_id": "cloister_physic_garden_garth",
		"secondary_diorama_id": "hospitalier_infirmary_ward",
		"culture_id": "imperial",
		"herb_yield_bonus_bp": 3500,
		"triage_bonus_bp": 3000,
		"brew_bonus_bp": 500,
		"pilgrim_bonus_bp": 1000,
		"heraldry": {"division": "cross", "field_primary": "azure", "field_secondary": "argent", "charge": "oak", "charge_tincture": "or"},
		"motto": "Mercy in Herb, Hearth and Linen",
	},
	"golden_skep": {
		"order_id": "golden_skep",
		"name": "Brethren of the Golden Skep",
		"vocation": "Trappist Brewers & Apiarists",
		"diorama_id": "monastic_apiary_and_brewhouse",
		"secondary_diorama_id": "cloister_physic_garden_garth",
		"culture_id": "hearthfolk",
		"herb_yield_bonus_bp": 1500,
		"triage_bonus_bp": 1000,
		"brew_bonus_bp": 3500,
		"pilgrim_bonus_bp": 1500,
		"heraldry": {"division": "chevron", "field_primary": "vert", "field_secondary": "or", "charge": "star", "charge_tincture": "argent"},
		"motto": "By Honeycomb and Copper Mash-Tun",
	},
	"true_reliquary": {
		"order_id": "true_reliquary",
		"name": "Wardens of the True Reliquary",
		"vocation": "Scholars, Reliquary Keepers & Pilgrimage Guides",
		"diorama_id": "abbey_reliquary_high_altar",
		"secondary_diorama_id": "cloister_physic_garden_garth",
		"culture_id": "imperial",
		"herb_yield_bonus_bp": 1000,
		"triage_bonus_bp": 1500,
		"brew_bonus_bp": 1000,
		"pilgrim_bonus_bp": 3000,
		"heraldry": {"division": "per_pale", "field_primary": "gules", "field_secondary": "purpure", "charge": "crown", "charge_tincture": "or"},
		"motto": "Custodians of the Unbroken Light",
	},
}

const ORDER_SEQUENCE: Array[String] = ["silver_cloister", "golden_skep", "true_reliquary"]

const FALLBACK_SETTLEMENTS := [
	{"id": 3101, "name": "St. Aurelian's Ford",  "owner": 101, "population": 1450, "role": "sacred_abbey"},
	{"id": 3102, "name": "Honeybrook Priory",    "owner": 101, "population": 1120, "role": "pilgrim_road_hub"},
	{"id": 3103, "name": "Highminster See",      "owner": 102, "population": 1820, "role": "bishopric_see"},
	{"id": 3104, "name": "Ashenvale Crossing",   "owner": 103, "population": 940,  "role": "pilgrim_road_hub"},
]

const ABBEY_COMMANDS := [
	[&"abbey_endow_and_cultivate", CommandOps.Route.SIM, ["abbey_id", "action"],      {"abbey_id": TYPE_INT, "action": TYPE_STRING}],
	[&"abbey_enshrine_relic",      CommandOps.Route.SIM, ["abbey_id", "relic_mode"],  {"abbey_id": TYPE_INT, "relic_mode": TYPE_STRING}],
	[&"abbey_audit_reliquary",     CommandOps.Route.SIM, ["abbey_id"],                {"abbey_id": TYPE_INT}],
	[&"abbey_infirmary_triage",    CommandOps.Route.SIM, ["abbey_id", "target_kind"], {"abbey_id": TYPE_INT, "target_kind": TYPE_STRING}],
	[&"abbey_sanctuary_action",    CommandOps.Route.SIM, ["abbey_id", "action"],      {"abbey_id": TYPE_INT, "action": TYPE_STRING}],
]

# ---- Authoritative Fixed-Point Simulation State ----
var world_seed: int = 8181818181818181
var current_tick: int = 1440 * 14
var current_day: int = 14
var current_year: int = 104
var current_season: String = "Spring"
var feast_season_active: bool = true

var chronicle_bound: bool = false
var chronicle_state_hash: String = ""
var orthodox_faith_id: int = 0
var orthodox_faith_name: String = "Orthodox Cloister Communion"

var next_abbey_seq: int = 1
var next_relic_seq: int = 1
var next_cask_seq: int = 1
var next_triage_seq: int = 1
var next_sanctuary_seq: int = 1
var next_audit_seq: int = 1
var _notice_seq: int = 1

var realms: Dictionary = {}             # int realm_id -> Dictionary
var abbeys: Dictionary = {}             # int abbey_id ($i64) -> Dictionary
var pilgrim_roads: Array[Dictionary] = []
var slots: Dictionary = {}              # int player_slot (0..254) -> Dictionary
var relics: Dictionary = {}             # int relic_record_id ($i64) -> Dictionary
var monastic_casks: Dictionary = {}     # int cask_record_id ($i64) -> Dictionary
var sanctuaries: Dictionary = {}        # int player_slot -> Dictionary (active/latest sanctuary record)

var audit_log: Array[Dictionary] = []
var triage_log: Array[Dictionary] = []
var sanctuary_log: Array[Dictionary] = []
var pilgrimage_log: Array[Dictionary] = []
var command_history: Array[Dictionary] = []

# Zero-drift global copper ledger reconciliation totals
var total_endowments_cp: int = 0
var total_alms_collected_cp: int = 0
var total_cellar_sales_cp: int = 0
var total_penance_paid_cp: int = 0

# Live optional cross-system references (attached at runtime; never serialized directly)
var notice_feed: NoticeFeed = null
var item_ledger: ItemLedger = null
var religion_sim: ReligionMythsSim = null
var herbalism_sim: HerbalismSim = null
var disease_sim: FullNeedsDiseaseSim = null
var culinary_sim: CulinaryBrewingSim = null
var weather_sim: WeatherClimateSim = null
var trial_sim: TrialSim = null
var excavation_sim: ExcavationSim = null


func _init(p_world_seed: int = 8181818181818181, p_start_tick: int = 1440 * 14, p_year: int = 104) -> void:
	world_seed = p_world_seed
	current_tick = maxi(0, p_start_tick)
	@warning_ignore("integer_division")
	current_day = maxi(1, current_tick / TICKS_PER_DAY)
	current_year = maxi(1, p_year)
	_sync_season_from_day()
	ensure_commands_registered()
	_seed_fallback_abbeys()


static func ensure_commands_registered() -> bool:
	var all_ok := true
	for row: Array in ABBEY_COMMANDS:
		if not CommandOps.register(row[0] as StringName, int(row[1]) as CommandOps.Route, row[2] as Array, row[3] as Dictionary):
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


func _alloc_id64(tag: int, slot: int, seq: int) -> int:
	var salt := RealmRng.draw_u64(world_seed, (slot + 1) * 193 + seq * 37, RealmRng.STREAM_SYS_ID_SALT, seq, tag >> 56) & 0x0000FFFFFFFFFFFF
	return tag | (salt & 0x00FFFFFFFFFFFFFF)


@warning_ignore("integer_division")
func _sync_season_from_day() -> void:
	var doy := posmod(current_day - 1, DAYS_PER_YEAR)
	var sidx := clampi(doy / DAYS_PER_SEASON, 0, 3)
	current_season = SEASONS[sidx]


func _seed_fallback_abbeys() -> void:
	realms.clear()
	abbeys.clear()
	pilgrim_roads.clear()
	next_abbey_seq = 1

	realms[101] = {"id": 101, "name": "Crown of Valenmere", "alive": true}
	realms[102] = {"id": 102, "name": "Bishopric of Highminster", "alive": true}
	realms[103] = {"id": 103, "name": "March of Ashenvale", "alive": true}

	var prev_id := 0
	for i in FALLBACK_SETTLEMENTS.size():
		var sd: Dictionary = FALLBACK_SETTLEMENTS[i]
		var order_id: String = ORDER_SEQUENCE[i % ORDER_SEQUENCE.size()]
		var abbey := _create_abbey_record(
			int(sd["id"]),
			String(sd["name"]),
			int(sd["owner"]),
			int(sd["population"]),
			String(sd["role"]),
			order_id,
			i
		)
		var aid := int(abbey["abbey_id"])
		abbeys[aid] = abbey
		if prev_id != 0:
			_link_pilgrim_road(prev_id, aid, 18 + i * 7)
		prev_id = aid


func _create_abbey_record(
	setl_id: int,
	setl_name: String,
	owner_realm: int,
	population: int,
	role: String,
	order_id: String,
	idx: int
) -> Dictionary:
	var ospec: Dictionary = MONASTIC_ORDERS[order_id]
	var seq := next_abbey_seq
	next_abbey_seq += 1
	var aid := _alloc_id64(ABBEY_ID_TAG, idx, seq)
	var hspec: Dictionary = ospec["heraldry"]
	var abbey_title := "%s Abbey of %s" % [String(ospec["name"]).get_slice(" of ", 1), setl_name]
	var arms := HeraldryGenerator.generate_arms(world_seed, setl_id * 43 + seq * 17, String(ospec["culture_id"]), {
		"entity_kind": "monastic_abbey",
		"entity_name": abbey_title,
		"banner_shape": "swallowtail",
		"division": String(hspec["division"]),
		"field_primary": String(hspec["field_primary"]),
		"field_secondary": String(hspec["field_secondary"]),
		"charge": String(hspec["charge"]),
		"charge_tincture": String(hspec["charge_tincture"]),
	})
	@warning_ignore("integer_division")
	var base_pilgrims := maxi(12, population / 75)
	return {
		"abbey_id": aid,
		"settlement_id": setl_id,
		"settlement_name": setl_name,
		"abbey_name": abbey_title,
		"owner_realm": owner_realm,
		"population": population,
		"role": role,
		"order_id": order_id,
		"order_name": String(ospec["name"]),
		"vocation": String(ospec["vocation"]),
		"diorama_id": String(ospec["diorama_id"]),
		"arms": arms,
		"faith_id": orthodox_faith_id,
		"patron_slot": -1,
		"treasury_cp": 400,
		"alms_lifetime_cp": 0,
		"cellar_revenue_cp": 0,
		"tavern_spillover_cp": 0,
		"hospitality_capacity": 48 + idx * 12,
		"piety_bp": 6200 + idx * 150,
		"settlement_goodwill_bp": 5500,
		"physic_garden_level": 1,
		"herb_stock": 0,
		"plague_ward_cases": 18 if (idx == 0) else 8,
		"patients_cured_total": 0,
		"brewhouse_vintages_ready": 0,
		"pilgrim_daily_base": base_pilgrims,
		"pilgrim_last_day": base_pilgrims,
		"pilgrims_total": 0,
		"relic_record_id": 0,
		"relic_name": "",
		"relic_authentic": false,
		"relic_audited": false,
		"relic_status": "empty",
		"relic_ledger_item_id": 0,
		"relic_religion_id": 0,
		"interdict_active": false,
		"interdict_reason": "",
		"sanctuary_slots_active": [],
	}


func _link_pilgrim_road(from_abbey_id: int, to_abbey_id: int, leagues: int) -> void:
	var a: Dictionary = abbeys[from_abbey_id]
	var b: Dictionary = abbeys[to_abbey_id]
	pilgrim_roads.append({
		"from_abbey_id": from_abbey_id,
		"from_name": String(a["settlement_name"]),
		"to_abbey_id": to_abbey_id,
		"to_name": String(b["settlement_name"]),
		"leagues": leagues,
		"wayshrines": maxi(2, leagues / 6),
		"annual_pilgrims": 0,
	})


# ==============================================================================
# Live Cross-System Subsystem Bridges
# ==============================================================================

func attach_subsystems(
	p_notice_feed: NoticeFeed = null,
	p_item_ledger: ItemLedger = null,
	p_religion_sim: ReligionMythsSim = null,
	p_herbalism_sim: HerbalismSim = null,
	p_disease_sim: FullNeedsDiseaseSim = null,
	p_culinary_sim: CulinaryBrewingSim = null,
	p_weather_sim: WeatherClimateSim = null,
	p_trial_sim: TrialSim = null,
	p_excavation_sim: ExcavationSim = null
) -> void:
	if p_notice_feed != null:
		notice_feed = p_notice_feed
		for sl: int in active_slots():
			if not notice_feed.has_slot(sl):
				notice_feed.register_slot(sl)
	if p_item_ledger != null:
		item_ledger = p_item_ledger
	if p_religion_sim != null:
		religion_sim = p_religion_sim
		if notice_feed != null and religion_sim.notice_feed == null:
			religion_sim.notice_feed = notice_feed
		_ensure_orthodox_faith()
	if p_herbalism_sim != null:
		herbalism_sim = p_herbalism_sim
		if notice_feed != null:
			herbalism_sim.attach_notice_feed(notice_feed)
	if p_disease_sim != null:
		disease_sim = p_disease_sim
		if notice_feed != null and disease_sim.notice_feed == null:
			disease_sim.notice_feed = notice_feed
	if p_culinary_sim != null:
		culinary_sim = p_culinary_sim
		if notice_feed != null:
			culinary_sim.attach_notice_feed(notice_feed)
	if p_weather_sim != null:
		weather_sim = p_weather_sim
	if p_trial_sim != null:
		trial_sim = p_trial_sim
		if notice_feed != null and trial_sim.notice_feed == null:
			trial_sim.notice_feed = notice_feed
	if p_excavation_sim != null:
		excavation_sim = p_excavation_sim
		if notice_feed != null:
			excavation_sim.attach_notice_feed(notice_feed)


func _ensure_orthodox_faith() -> void:
	if religion_sim == null:
		return
	if orthodox_faith_id != 0 and religion_sim.faiths.has(orthodox_faith_id):
		return
	# Prefer an existing low-iconoclasm faith or found the Orthodox Cloister Communion!
	var keys := _sorted_int_keys(religion_sim.faiths)
	if not keys.is_empty():
		orthodox_faith_id = keys[0]
		orthodox_faith_name = String((religion_sim.faiths[orthodox_faith_id] as Dictionary).get("name", orthodox_faith_name))
	else:
		var setl_ids: Array[int] = []
		for aid: int in _sorted_int_keys(abbeys):
			setl_ids.append(int((abbeys[aid] as Dictionary)["settlement_id"]))
		var fres := religion_sim.found_faith("Orthodox Cloister Communion", "imperial", {
			"asceticism": 45,
			"charity": 75,
			"zeal": 55,
			"iconoclasm": -55,   # Venerates sacred reliquaries strongly!
			"afterlife": 68,
		}, {
			"structure": "hierarchical",
			"founded_year": current_year,
			"founded_tick": current_tick,
			"settlement_ids": setl_ids,
		})
		if bool(fres.get("ok", false)):
			orthodox_faith_id = int(fres["faith_id"])
			orthodox_faith_name = "Orthodox Cloister Communion"
	for aid: int in _sorted_int_keys(abbeys):
		(abbeys[aid] as Dictionary)["faith_id"] = orthodox_faith_id


## Anchors sacred abbey towns, pilgrim road hubs & bishoprics directly from live C++ `Chronicle`!
func sync_from_chronicle(chronicle: Object) -> Dictionary:
	if chronicle == null or not chronicle.has_method(&"get_settlements"):
		return {"ok": false, "error": "invalid_chronicle", "chronicle_bound": false}
	var raw_setls: Variant = chronicle.call(&"get_settlements")
	if not (raw_setls is Array) or (raw_setls as Array).is_empty():
		return {"ok": false, "error": "empty_chronicle_settlements", "chronicle_bound": false}

	chronicle_bound = true
	if chronicle.has_method(&"get_year"):
		current_year = maxi(1, int(chronicle.call(&"get_year")))
	if chronicle.has_method(&"get_tick"):
		current_tick = maxi(current_tick, int(chronicle.call(&"get_tick")))
		@warning_ignore("integer_division")
		current_day = maxi(1, current_tick / TICKS_PER_DAY)
		_sync_season_from_day()
	if chronicle.has_method(&"state_hash"):
		chronicle_state_hash = String(chronicle.call(&"state_hash"))

	realms.clear()
	if chronicle.has_method(&"get_realms"):
		var raw_r: Variant = chronicle.call(&"get_realms")
		if raw_r is Array:
			for rv in (raw_r as Array):
				if rv is Dictionary:
					var rd: Dictionary = rv
					var rid := int(rd.get("id", 0))
					realms[rid] = {
						"id": rid,
						"name": String(rd.get("name", "Realm %d" % rid)),
						"alive": bool(rd.get("alive", true)),
					}

	var sorted_setls: Array[Dictionary] = []
	for sv in (raw_setls as Array):
		if sv is Dictionary:
			sorted_setls.append((sv as Dictionary).duplicate(true))
	sorted_setls.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return int(a.get("id", 0)) < int(b.get("id", 0))
	)

	abbeys.clear()
	pilgrim_roads.clear()
	next_abbey_seq = 1
	var roles := ["sacred_abbey", "pilgrim_road_hub", "bishopric_see"]
	var count := mini(6, sorted_setls.size())
	var prev_id := 0
	for i in range(count):
		var sd: Dictionary = sorted_setls[i]
		var sid := int(sd.get("id", 3101 + i))
		var sname := String(sd.get("name", "Abbey Town %d" % sid))
		var pop := maxi(240, int(sd.get("pop", sd.get("population", 850))))
		var owner := int(sd.get("owner", 0))
		var order_id: String = ORDER_SEQUENCE[i % ORDER_SEQUENCE.size()]
		var role_s: String = roles[i % roles.size()]
		var abbey := _create_abbey_record(sid, sname, owner, pop, role_s, order_id, i)
		var aid := int(abbey["abbey_id"])
		abbeys[aid] = abbey
		if prev_id != 0:
			var dist := 14 + (sid % 19)
			_link_pilgrim_road(prev_id, aid, dist)
		prev_id = aid

	if religion_sim != null:
		_ensure_orthodox_faith()

	return {
		"ok": true,
		"chronicle_bound": true,
		"abbey_count": abbeys.size(),
		"road_count": pilgrim_roads.size(),
		"realm_count": realms.size(),
		"year": current_year,
		"chronicle_state_hash": chronicle_state_hash,
	}


# ==============================================================================
# Slot Lifecycle (STRICTLY MULTIPLAYER_READY — ZERO SINGLETONS)
# ==============================================================================

func register_slot(
	slot: int,
	display_name: String,
	title_role: String = "Abbey Patron",
	culture_id: String = "imperial",
	start_coin_cp: int = 3000,
	person_id: int = 0
) -> Dictionary:
	if not is_valid_slot(slot):
		return {"ok": false, "error": "invalid_slot"}
	if start_coin_cp < 0:
		return {"ok": false, "error": "negative_start_coin"}
	var clean_name := display_name.strip_edges()
	if clean_name == "":
		clean_name = "Brother Slot %d" % slot
	var pid := person_id if person_id != 0 else (88000 + slot)
	var arms := HeraldryGenerator.generate_arms(world_seed, pid * 29 + slot * 13 + 7, culture_id, {
		"entity_kind": "monastic_patron",
		"entity_name": clean_name,
		"banner_shape": "swallowtail",
	})
	slots[slot] = {
		"slot": slot,
		"person_id": pid,
		"display_name": clean_name,
		"title_role": title_role,
		"culture_id": culture_id,
		"coin_cp": start_coin_cp,
		"alms_received_cp": 0,
		"endowments_paid_cp": 0,
		"cellar_earned_cp": 0,
		"penance_paid_cp": 0,
		"piety_bp": 5500,
		"reputation": 15,
		"excommunicated": false,
		"interdicted_abbeys": [],
		"patron_abbeys": [],
		"relics_enshrined": [],
		"forgeries_exposed": 0,
		"cures_performed": 0,
		"vintages_bottled": 0,
		"sanctuary_claims": 0,
		"sanctuary_violations": 0,
		"herbs_harvested": 0,
		"command_seq": 0,
		"arms": arms,
	}
	if notice_feed != null and not notice_feed.has_slot(slot):
		notice_feed.register_slot(slot)
	if religion_sim != null and not religion_sim.has_slot(slot):
		religion_sim.register_slot(slot)
	if herbalism_sim != null and not herbalism_sim.is_slot_active(slot):
		herbalism_sim.join_slot(slot, pid, clean_name)
	if disease_sim != null and not disease_sim.has_slot(slot):
		disease_sim.register_slot(slot)
	if culinary_sim != null and not culinary_sim.has_slot(slot):
		culinary_sim.join_slot(slot, pid, clean_name, start_coin_cp, culture_id)
	if trial_sim != null:
		trial_sim.ensure_slot(slot, start_coin_cp, 15)
	return {"ok": true, "slot": slot, "state": get_slot_state(slot)}


func has_slot(slot: int) -> bool:
	return is_valid_slot(slot) and slots.has(slot)


func active_slots() -> Array[int]:
	return _sorted_int_keys(slots)


func get_slot_state(slot: int) -> Dictionary:
	return (slots[slot] as Dictionary).duplicate(true) if slots.has(slot) else {}


func get_abbey(abbey_id: int) -> Dictionary:
	return (abbeys[abbey_id] as Dictionary).duplicate(true) if abbeys.has(abbey_id) else {}


func list_abbey_ids() -> Array[int]:
	return _sorted_int_keys(abbeys)


func abbey_id_for_order(order_id: String) -> int:
	for aid: int in _sorted_int_keys(abbeys):
		if String((abbeys[aid] as Dictionary)["order_id"]) == order_id:
			return aid
	return _sorted_int_keys(abbeys)[0] if not abbeys.is_empty() else 0


func get_sanctuary(slot: int) -> Dictionary:
	return (sanctuaries[slot] as Dictionary).duplicate(true) if sanctuaries.has(slot) else {}


# ==============================================================================
# Authoritative Command Entry Point (5 Slot-Scoped CommandOps)
# ==============================================================================

func execute_command(cmd: GameCommand) -> Dictionary:
	if cmd == null:
		return {"ok": false, "error": "null_command"}
	return submit_command(cmd.slot, cmd.op, cmd.args)


func submit_command(slot: int, op: StringName, args: Dictionary = {}) -> Dictionary:
	if not has_slot(slot):
		return {"ok": false, "error": "unregistered_slot"}
	var chk := CommandOps.check_args(op, args)
	if chk != "":
		return {"ok": false, "error": "invalid_command_args:%s" % chk}

	var res: Dictionary
	match op:
		&"abbey_endow_and_cultivate":
			res = _cmd_endow_and_cultivate(slot, args)
		&"abbey_enshrine_relic":
			res = _cmd_enshrine_relic(slot, args)
		&"abbey_audit_reliquary":
			res = _cmd_audit_reliquary(slot, args)
		&"abbey_infirmary_triage":
			res = _cmd_infirmary_triage(slot, args)
		&"abbey_sanctuary_action":
			res = _cmd_sanctuary_action(slot, args)
		_:
			return {"ok": false, "error": "unknown_abbey_op:%s" % String(op)}

	if bool(res.get("ok", false)):
		var sl: Dictionary = slots[slot]
		sl["command_seq"] = int(sl["command_seq"]) + 1
		command_history.append({
			"slot": slot,
			"op": String(op),
			"abbey_id": int(args.get("abbey_id", 0)),
			"tick": current_tick,
			"day": current_day,
		})
	return res


# ==============================================================================
# Command 1: Cloister Physic Garden Endowment, Herb Harvest & Abbey Brewhouse
# ==============================================================================

@warning_ignore("integer_division")
func _cmd_endow_and_cultivate(slot: int, args: Dictionary) -> Dictionary:
	var aid := int(args["abbey_id"])
	if not abbeys.has(aid):
		return {"ok": false, "error": "unknown_abbey_id"}
	var action := String(args["action"]).strip_edges().to_lower()
	var ab: Dictionary = abbeys[aid]
	var sl: Dictionary = slots[slot]
	var ospec: Dictionary = MONASTIC_ORDERS[String(ab["order_id"])]

	match action:
		"endow_physic_garden":
			var cost := maxi(1, int(args.get("amount_cp", ENDOW_GARDEN_COST_CP)))
			if int(sl["coin_cp"]) < cost:
				return {"ok": false, "error": "insufficient_coin_cp"}
			sl["coin_cp"] = int(sl["coin_cp"]) - cost
			sl["endowments_paid_cp"] = int(sl["endowments_paid_cp"]) + cost
			ab["treasury_cp"] = int(ab["treasury_cp"]) + cost
			total_endowments_cp += cost
			ab["physic_garden_level"] = mini(3, int(ab["physic_garden_level"]) + 1)
			ab["hospitality_capacity"] = int(ab["hospitality_capacity"]) + 16
			ab["piety_bp"] = mini(BPS_SCALE, int(ab["piety_bp"]) + 450)
			sl["piety_bp"] = mini(BPS_SCALE, int(sl["piety_bp"]) + 520)
			if int(ab["patron_slot"]) < 0:
				ab["patron_slot"] = slot
			if not (aid in (sl["patron_abbeys"] as Array)):
				(sl["patron_abbeys"] as Array).append(aid)
			var n_routed := _emit_notice_deed(slot, "Gift", int(ab["settlement_id"]),
				"%s endowed %d cp to the Cloister Physic Garden of %s (Tier %d)." % [
					String(sl["display_name"]), cost, String(ab["abbey_name"]), int(ab["physic_garden_level"])
				])
			return {
				"ok": true,
				"action": action,
				"abbey_id": aid,
				"cost_cp": cost,
				"physic_garden_level": int(ab["physic_garden_level"]),
				"abbey_treasury_cp": int(ab["treasury_cp"]),
				"slot_coin_cp": int(sl["coin_cp"]),
				"notice_routed": n_routed,
			}

		"harvest_physic_garden":
			var species := String(args.get("species_id", "feverfew")).strip_edges().to_lower()
			var harvested := 0
			var potency_bps := 8000
			var used_live_botany := false
			var season_now := current_season

			if herbalism_sim != null:
				if weather_sim != null:
					herbalism_sim.sync_weather_from_sim(weather_sim)
					season_now = herbalism_sim.season
				else:
					herbalism_sim.set_climate_state(current_season, "clear", 0, 160)
				if not herbalism_sim.is_slot_active(slot):
					herbalism_sim.join_slot(slot, int(sl["person_id"]), String(sl["display_name"]))
				var biome_use := "alpine" if (species == "frostleaf") else "temperate_meadow"
				var patch_r := herbalism_sim.spawn_patch(species, biome_use, 12, 12, int(ab["settlement_id"]))
				if bool(patch_r.get("ok", false)):
					var pid := int(patch_r["patch_id"])
					var fr := herbalism_sim.forage_specimen(slot, pid, "root_sparing", item_ledger)
					if not bool(fr.get("ok", false)):
						return {
							"ok": false,
							"error": String(fr.get("error", "harvest_failed")),
							"species_id": species,
							"season": season_now,
						}
					used_live_botany = true
					harvested = int(fr.get("qty", 2))
					potency_bps = int(fr.get("potency_bps", 8000))

			if not used_live_botany:
				if season_now == "Winter" and (species == "feverfew" or species == "sunbloom"):
					return {"ok": false, "error": "dormant_in_winter", "species_id": species, "season": season_now}
				harvested = 2

			# Cloister Garden tier & Order of the Silver Cloister yield bonus!
			var bonus_bp := int(ospec["herb_yield_bonus_bp"]) + (int(ab["physic_garden_level"]) - 1) * 2500
			var total_qty := maxi(harvested, (harvested * (BPS_SCALE + bonus_bp)) / BPS_SCALE)
			ab["herb_stock"] = int(ab["herb_stock"]) + total_qty
			sl["herbs_harvested"] = int(sl["herbs_harvested"]) + total_qty
			var n_routed := _emit_notice_event(slot, "Harvest", int(ab["settlement_id"]),
				"Harvested %d bundles of %s from the Cloister Physic Garden of %s (%d bp potency)." % [
					total_qty, species, String(ab["abbey_name"]), potency_bps
				], true)
			return {
				"ok": true,
				"action": action,
				"abbey_id": aid,
				"species_id": species,
				"season": season_now,
				"harvested_qty": total_qty,
				"potency_bps": potency_bps,
				"abbey_herb_stock": int(ab["herb_stock"]),
				"used_live_botany": used_live_botany,
				"notice_routed": n_routed,
			}

		"brew_monastic_cask":
			var style := String(args.get("brew_style", "trappist_ale")).strip_edges().to_lower()
			var cult_key := "fjordfolk" if (style == "honeycomb_mead" or style == "mead") else "hearthfolk"
			var brew_label := "Abbey Honeycomb Mead" if cult_key == "fjordfolk" else "Trappist Abbey Amber Ale"
			if int(sl["coin_cp"]) < BREW_SUPPLIES_COST_CP:
				return {"ok": false, "error": "insufficient_coin_cp"}
			sl["coin_cp"] = int(sl["coin_cp"]) - BREW_SUPPLIES_COST_CP
			ab["treasury_cp"] = int(ab["treasury_cp"]) + BREW_SUPPLIES_COST_CP

			var culinary_cask_id := 0
			var used_live_culinary := false
			if culinary_sim != null:
				if not culinary_sim.has_slot(slot):
					culinary_sim.join_slot(slot, int(sl["person_id"]), String(sl["display_name"]), int(sl["coin_cp"]), cult_key)
				# Stock monastic apiary honey + cloister barley/herbs into live CulinaryBrewingSim pantry!
				culinary_sim.stock_pantry(slot, {
					"barley": 4,
					"honey": 4,
					"feverfew": 2,
					"frostleaf": 2,
					"myrrh_resin": 2,
				})
				var br := culinary_sim.submit_command(slot, &"culinary_brew_cask", {"culture_id": cult_key, "sealed": true}, item_ledger)
				if bool(br.get("ok", false)):
					culinary_cask_id = int(br["cask_id"])
					used_live_culinary = true

			var cseq := next_cask_seq
			next_cask_seq += 1
			var rec_id := _alloc_id64(CASK_REC_TAG, slot, cseq)
			var base_val := 155 if cult_key == "fjordfolk" else 120
			var bonus_val := (base_val * (BPS_SCALE + int(ospec["brew_bonus_bp"]))) / BPS_SCALE
			var rec := {
				"cask_record_id": rec_id,
				"culinary_cask_id": culinary_cask_id,
				"abbey_id": aid,
				"slot": slot,
				"brew_style": style,
				"brew_name": brew_label,
				"culture_id": cult_key,
				"aged_days": 0,
				"stage": "new",
				"base_value_cp": bonus_val,
				"current_value_cp": bonus_val,
				"bottled": false,
				"ledger_item_id": 0,
				"used_live_culinary": used_live_culinary,
			}
			monastic_casks[rec_id] = rec
			return {
				"ok": true,
				"action": action,
				"abbey_id": aid,
				"cask_record_id": rec_id,
				"culinary_cask_id": culinary_cask_id,
				"brew_name": brew_label,
				"used_live_culinary": used_live_culinary,
				"cask": rec.duplicate(true),
			}

		"bottle_abbey_vintage":
			var cid := int(args.get("cask_record_id", 0))
			if not monastic_casks.has(cid):
				return {"ok": false, "error": "unknown_cask_record_id"}
			var rec: Dictionary = monastic_casks[cid]
			if int(rec["slot"]) != slot:
				return {"ok": false, "error": "cask_owned_by_other_slot"}
			if bool(rec["bottled"]):
				return {"ok": false, "error": "cask_already_bottled"}

			var ledger_iid := 0
			if culinary_sim != null and int(rec["culinary_cask_id"]) != 0:
				var bot_r := culinary_sim.submit_command(slot, &"culinary_bottle_vintage", {
					"cask_id": int(rec["culinary_cask_id"]),
				}, item_ledger)
				if bool(bot_r.get("ok", false)):
					ledger_iid = int(bot_r.get("ledger_item_id", 0))
					var bdict: Dictionary = bot_r.get("bottle", {})
					if bdict.has("stage"):
						rec["stage"] = String(bdict["stage"])
			if ledger_iid == 0 and item_ledger != null and item_ledger.is_slot_active(slot):
				ledger_iid = _mint_monastic_vintage_item(slot, ab, rec)

			_recompute_monastic_cask(rec)
			rec["bottled"] = true
			rec["ledger_item_id"] = ledger_iid
			var sale_cp := int(rec["current_value_cp"])
			var abbey_cut := (sale_cp * 4000) / BPS_SCALE
			var slot_cut := sale_cp - abbey_cut
			ab["treasury_cp"] = int(ab["treasury_cp"]) + abbey_cut
			ab["cellar_revenue_cp"] = int(ab["cellar_revenue_cp"]) + abbey_cut
			ab["brewhouse_vintages_ready"] = int(ab["brewhouse_vintages_ready"]) + 1
			sl["coin_cp"] = int(sl["coin_cp"]) + slot_cut
			sl["cellar_earned_cp"] = int(sl["cellar_earned_cp"]) + slot_cut
			sl["vintages_bottled"] = int(sl["vintages_bottled"]) + 1
			total_cellar_sales_cp += sale_cp

			var n_routed := _emit_notice_event(slot, "Crafted", int(ab["settlement_id"]),
				"Bottled %s (%s, %dd) at %s — cellar trade +%d cp." % [
					String(rec["brew_name"]), String(rec["stage"]), int(rec["aged_days"]), String(ab["abbey_name"]), sale_cp
				], true)
			return {
				"ok": true,
				"action": action,
				"abbey_id": aid,
				"cask_record_id": cid,
				"stage": String(rec["stage"]),
				"aged_days": int(rec["aged_days"]),
				"sale_cp": sale_cp,
				"abbey_cut_cp": abbey_cut,
				"slot_cut_cp": slot_cut,
				"ledger_item_id": ledger_iid,
				"notice_routed": n_routed,
			}

		_:
			return {"ok": false, "error": "unknown_cultivate_action:%s" % action}


# ==============================================================================
# Command 2 & 3: Reliquary Enshrinement (Authentic $i64 vs Forged) & Inquisitorial Audit
# ==============================================================================

func _cmd_enshrine_relic(slot: int, args: Dictionary) -> Dictionary:
	var aid := int(args["abbey_id"])
	if not abbeys.has(aid):
		return {"ok": false, "error": "unknown_abbey_id"}
	var mode := String(args["relic_mode"]).strip_edges().to_lower()
	if mode != "authentic" and mode != "forged":
		return {"ok": false, "error": "invalid_relic_mode"}

	var ab: Dictionary = abbeys[aid]
	var sl: Dictionary = slots[slot]
	if bool(ab["interdict_active"]):
		return {"ok": false, "error": "abbey_under_interdict"}
	if int(ab["relic_record_id"]) != 0 and String(ab["relic_status"]) != "confiscated_fraud":
		return {"ok": false, "error": "reliquary_already_occupied"}

	var is_auth := (mode == "authentic")
	var fee_cp := AUTH_RELIC_CONSECRATE_CP if is_auth else FORGE_RELIC_COST_CP
	if int(sl["coin_cp"]) < fee_cp:
		return {"ok": false, "error": "insufficient_coin_cp"}

	var rname := String(args.get("relic_name", "")).strip_edges()
	if rname == "":
		rname = "Gilded Reliquary of St. Aurelian's Lantern" if is_auth else "Gilded Lead Finger of 'St. Baldric' (Forged)"

	# Authentic relic MUST resolve to a genuine promoted $i64 ItemLedger artifact!
	var ledger_iid := int(args.get("ledger_item_id", 0))
	if is_auth:
		if ledger_iid != 0 and item_ledger != null:
			var existing := item_ledger.get_item(slot, ledger_iid)
			if existing == null:
				return {"ok": false, "error": "relic_item_not_in_slot_ledger"}
			if existing.display_name != "":
				rname = existing.display_name
		elif item_ledger != null and item_ledger.is_slot_active(slot):
			ledger_iid = _mint_authentic_saints_relic_item(slot, ab, rname)
		else:
			# Still mint deterministic >2^53 $i64 ID even if ledger omitted
			ledger_iid = _alloc_id64(RELIC_ID_TAG, slot, next_relic_seq + 100)
	else:
		# Forged relic is NOT an authenticated promoted Saint's Relic
		ledger_iid = 0

	# Exact zero-drift copper fee transfer
	sl["coin_cp"] = int(sl["coin_cp"]) - fee_cp
	ab["treasury_cp"] = int(ab["treasury_cp"]) + fee_cp

	var rseq := next_relic_seq
	next_relic_seq += 1
	var rrec_id := _alloc_id64(RELIC_ID_TAG, slot, rseq)

	# Bridge authentic relic directly into live ReligionMythsSim!
	var rel_sim_id := 0
	var rel_veneration: Dictionary = {}
	if religion_sim != null:
		_ensure_orthodox_faith()
		if is_auth and orthodox_faith_id != 0:
			var rres := religion_sim.enshrine_relic(
				orthodox_faith_id,
				int(ab["settlement_id"]),
				rname,
				int(sl["person_id"]),
				0,
				3,
				slot
			)
			if bool(rres.get("ok", false)):
				rel_sim_id = int(rres["relic_id"])
			rel_veneration = religion_sim.compute_relic_veneration(int(ab["settlement_id"]))

	var rec := {
		"relic_record_id": rrec_id,
		"abbey_id": aid,
		"settlement_id": int(ab["settlement_id"]),
		"slot": slot,
		"relic_name": rname,
		"is_authentic": is_auth,
		"ledger_item_id": ledger_iid,
		"religion_relic_id": rel_sim_id,
		"enshrined_day": current_day,
		"audited": false,
		"status": "enshrined_authentic" if is_auth else "enshrined_unverified",
		"pilgrim_mult_bp": AUTHENTIC_RELIC_MULT_BP if is_auth else FORGED_RELIC_TEMP_MULT_BP,
	}
	relics[rrec_id] = rec

	ab["relic_record_id"] = rrec_id
	ab["relic_name"] = rname
	ab["relic_authentic"] = is_auth
	ab["relic_audited"] = false
	ab["relic_status"] = String(rec["status"])
	ab["relic_ledger_item_id"] = ledger_iid
	ab["relic_religion_id"] = rel_sim_id
	if int(ab["patron_slot"]) < 0:
		ab["patron_slot"] = slot
	if not (aid in (sl["patron_abbeys"] as Array)):
		(sl["patron_abbeys"] as Array).append(aid)
	(sl["relics_enshrined"] as Array).append(rrec_id)

	var n_routed := "none"
	if is_auth:
		ab["piety_bp"] = mini(BPS_SCALE, int(ab["piety_bp"]) + 1400)
		sl["piety_bp"] = mini(BPS_SCALE, int(sl["piety_bp"]) + 1100)
		n_routed = _emit_notice_event(slot, "Feast", int(ab["settlement_id"]),
			"Pilgrimage Boom! Authenticated Saint's Relic '%s' enshrined at %s (3x Pilgrim Influx!)." % [
				rname, String(ab["abbey_name"])
			], true)
	else:
		n_routed = _emit_notice_event(slot, "Rite", int(ab["settlement_id"]),
			"Unverified relic '%s' placed on display at %s awaiting Inquisitorial inspection." % [
				rname, String(ab["abbey_name"])
			], true)

	return {
		"ok": true,
		"abbey_id": aid,
		"relic_record_id": rrec_id,
		"relic_name": rname,
		"is_authentic": is_auth,
		"ledger_item_id": ledger_iid,
		"religion_relic_id": rel_sim_id,
		"pilgrim_mult_bp": int(rec["pilgrim_mult_bp"]),
		"veneration": rel_veneration,
		"notice_routed": n_routed,
	}


## Formal Inquisitorial Reliquary Audit:
##   - Authentic promoted $i64 Relic -> Canonized Authentic (piety & feast bonus!)
##   - Forged Fraudulent Relic -> `relic_fraud_exposed` + Papal/High-Cleric Interdict via
##     `ReligionMythsSim` + 85% pilgrim collapse strictly isolated to offending abbey & slot!
func _cmd_audit_reliquary(slot: int, args: Dictionary) -> Dictionary:
	var aid := int(args["abbey_id"])
	if not abbeys.has(aid):
		return {"ok": false, "error": "unknown_abbey_id"}
	var ab: Dictionary = abbeys[aid]
	var rrec_id := int(ab["relic_record_id"])
	if rrec_id == 0 or not relics.has(rrec_id):
		return {"ok": false, "error": "no_relic_enshrined"}
	var rec: Dictionary = relics[rrec_id]
	var owner_slot := int(rec["slot"])
	var aseq := next_audit_seq
	next_audit_seq += 1
	var audit_id := _alloc_id64(AUDIT_ID_TAG, owner_slot, aseq)

	var is_auth := bool(rec["is_authentic"]) and int(rec["ledger_item_id"]) > RealmRng.MAX_JSON_SAFE_INT
	rec["audited"] = true
	ab["relic_audited"] = true

	if is_auth:
		rec["status"] = "canonized_authentic"
		ab["relic_status"] = "canonized_authentic"
		ab["piety_bp"] = mini(BPS_SCALE, int(ab["piety_bp"]) + 800)
		if slots.has(owner_slot):
			var osl: Dictionary = slots[owner_slot]
			osl["piety_bp"] = mini(BPS_SCALE, int(osl["piety_bp"]) + 600)
		var entry := {
			"audit_id": audit_id,
			"abbey_id": aid,
			"relic_record_id": rrec_id,
			"owner_slot": owner_slot,
			"verdict": "canonized_authentic",
			"interdict_declared": false,
			"day": current_day,
		}
		audit_log.append(entry)
		var n_routed := _emit_notice_deed(owner_slot, "Consecrate", int(ab["settlement_id"]),
			"Inquisitorial Seal granted! '%s' at %s verified as an Authentic Saint's Relic." % [
				String(rec["relic_name"]), String(ab["abbey_name"])
			])
		return {
			"ok": true,
			"audit_id": audit_id,
			"abbey_id": aid,
			"verdict": "canonized_authentic",
			"event_code": "relic_verified_authentic",
			"interdict_declared": false,
			"notice_routed": n_routed,
		}

	# ---- FORGED FRAUDULENT RELIC CAUGHT -> `relic_fraud_exposed` + INTERDICT + PILGRIM COLLAPSE! ----
	rec["status"] = "relic_fraud_exposed"
	rec["pilgrim_mult_bp"] = INTERDICT_COLLAPSE_MULT_BP
	ab["relic_status"] = "relic_fraud_exposed"
	ab["interdict_active"] = true
	ab["interdict_reason"] = "relic_fraud_exposed"
	ab["piety_bp"] = maxi(500, int(ab["piety_bp"]) - 3600)
	ab["settlement_goodwill_bp"] = maxi(1000, int(ab["settlement_goodwill_bp"]) - 2500)

	var heresy_verdict := "interdict_proclaimed"
	var schism_pressure := 0
	if slots.has(owner_slot):
		var osl: Dictionary = slots[owner_slot]
		osl["forgeries_exposed"] = int(osl["forgeries_exposed"]) + 1
		osl["piety_bp"] = maxi(0, int(osl["piety_bp"]) - 3200)
		osl["reputation"] = clampi(int(osl["reputation"]) - 40, -100, 100)
		if not (aid in (osl["interdicted_abbeys"] as Array)):
			(osl["interdicted_abbeys"] as Array).append(aid)

	# Bridge scandal into live ReligionMythsSim (Heresy Accusation + Schism Pressure strictly for owner_slot!)
	if religion_sim != null:
		_ensure_orthodox_faith()
		if orthodox_faith_id != 0 and religion_sim.has_slot(owner_slot):
			var pid_offender := int((slots[owner_slot] as Dictionary)["person_id"]) if slots.has(owner_slot) else (88000 + owner_slot)
			var pname_offender := String((slots[owner_slot] as Dictionary)["display_name"]) if slots.has(owner_slot) else "Pedlar"
			var acc := religion_sim.accuse_heresy(
				owner_slot,
				orthodox_faith_id,
				pid_offender,
				int(ab["settlement_id"]),
				"relic_fraud_exposed: peddling forged saint's relic '%s'" % String(rec["relic_name"]),
				pname_offender,
				92
			)
			if bool(acc.get("ok", false)):
				heresy_verdict = String(acc.get("verdict", heresy_verdict))
			var sp_calc := religion_sim.compute_schism_pressure(orthodox_faith_id, {
				"asceticism": -40, "charity": -30, "zeal": 65, "iconoclasm": 70, "afterlife": -20,
			}, {"clergy_corruption": 90, "iconoclast_dispute": 75})
			schism_pressure = int(sp_calc.get("pressure", 0))

	# Emit scandal notices ONLY to the offending owner_slot (strict 2P co-op isolation!)
	var n_desec := _emit_notice_deed(owner_slot, "Desecrate", int(ab["settlement_id"]),
		"SCANDAL [relic_fraud_exposed]! '%s' at %s exposed as a counterfeit forgery — Interdict declared!" % [
			String(rec["relic_name"]), String(ab["abbey_name"])
		])
	var n_trial := _emit_notice_event(owner_slot, "WitchTrial", int(ab["settlement_id"]),
		"High-Cleric Interdict placed upon %s following forged relic fraud; pilgrimage collapses!" % String(ab["abbey_name"]), true)

	var entry := {
		"audit_id": audit_id,
		"abbey_id": aid,
		"relic_record_id": rrec_id,
		"owner_slot": owner_slot,
		"verdict": "relic_fraud_exposed",
		"heresy_verdict": heresy_verdict,
		"schism_pressure": schism_pressure,
		"interdict_declared": true,
		"day": current_day,
	}
	audit_log.append(entry)

	return {
		"ok": true,
		"audit_id": audit_id,
		"abbey_id": aid,
		"owner_slot": owner_slot,
		"verdict": "relic_fraud_exposed",
		"event_code": "relic_fraud_exposed",
		"interdict_declared": true,
		"heresy_verdict": heresy_verdict,
		"schism_pressure": schism_pressure,
		"pilgrim_mult_bp": INTERDICT_COLLAPSE_MULT_BP,
		"notice_desecrate": n_desec,
		"notice_interdict": n_trial,
	}


# ==============================================================================
# Command 4: Hospitalier Infirmary Triage (Live FullNeedsDiseaseSim + Plague Wards)
# ==============================================================================

func _cmd_infirmary_triage(slot: int, args: Dictionary) -> Dictionary:
	var aid := int(args["abbey_id"])
	if not abbeys.has(aid):
		return {"ok": false, "error": "unknown_abbey_id"}
	var tkind := String(args["target_kind"]).strip_edges().to_lower()
	if tkind != "slot_patient" and tkind != "plague_ward":
		return {"ok": false, "error": "invalid_target_kind"}

	var ab: Dictionary = abbeys[aid]
	var sl: Dictionary = slots[slot]
	if bool(ab["interdict_active"]):
		return {"ok": false, "error": "infirmary_closed_by_interdict"}

	var herbs_needed := 1 if tkind == "slot_patient" else 2
	if int(ab["herb_stock"]) < herbs_needed:
		return {
			"ok": false,
			"error": "insufficient_medicinal_herbs",
			"needed": herbs_needed,
			"have": int(ab["herb_stock"]),
		}

	var tseq := next_triage_seq
	next_triage_seq += 1
	var tid := _alloc_id64(TRIAGE_ID_TAG, slot, tseq)
	var ospec: Dictionary = MONASTIC_ORDERS[String(ab["order_id"])]

	if tkind == "slot_patient":
		var target_slot := int(args.get("target_slot", slot))
		if not is_valid_slot(target_slot):
			return {"ok": false, "error": "invalid_target_slot"}
		var cured_diseases: Array[String] = []
		var used_live_disease := false
		if disease_sim != null:
			var st_before := disease_sim.state_of(target_slot)
			var active_dis: Dictionary = st_before.get("diseases", {})
			if active_dis.is_empty():
				return {"ok": false, "error": "patient_has_no_active_disease"}
			var rem_id := "temple_blessing" if String(ab["order_id"]) == "silver_cloister" else "apothecary_purge"
			var cr := disease_sim.apply_remedy(target_slot, rem_id, "", current_tick, int(ab["settlement_id"]))
			if not bool(cr.get("ok", false)):
				return {"ok": false, "error": String(cr.get("error", "infirmary_remedy_failed"))}
			for cd in (cr.get("cured", []) as Array):
				cured_diseases.append(String(cd))
			# Rest & wash in clean Hospitalier linen beds!
			disease_sim.sleep_rest(target_slot, 8.0, 1.4, true)
			disease_sim.wash_clean(target_slot, 85.0)
			used_live_disease = true
		else:
			cured_diseases.append("camp_pox")

		ab["herb_stock"] = int(ab["herb_stock"]) - herbs_needed
		ab["patients_cured_total"] = int(ab["patients_cured_total"]) + 1
		var piety_gain := 420 + (int(ospec["triage_bonus_bp"]) / 15)
		ab["piety_bp"] = mini(BPS_SCALE, int(ab["piety_bp"]) + piety_gain)
		sl["piety_bp"] = mini(BPS_SCALE, int(sl["piety_bp"]) + piety_gain)
		sl["cures_performed"] = int(sl["cures_performed"]) + 1

		var trec := {
			"triage_id": tid,
			"abbey_id": aid,
			"slot": slot,
			"target_kind": "slot_patient",
			"target_slot": target_slot,
			"cured_diseases": cured_diseases,
			"herbs_consumed": herbs_needed,
			"piety_gain_bp": piety_gain,
			"day": current_day,
		}
		triage_log.append(trec)
		var n_routed := _emit_notice_deed(slot, "Heal", int(ab["settlement_id"]),
			"Hospitalier Infirmary at %s cured %s with Cloister Physic Garden remedies." % [
				String(ab["abbey_name"]), ", ".join(cured_diseases)
			])
		return {
			"ok": true,
			"triage_id": tid,
			"abbey_id": aid,
			"target_kind": "slot_patient",
			"target_slot": target_slot,
			"cured_diseases": cured_diseases,
			"used_live_disease": used_live_disease,
			"abbey_herb_stock": int(ab["herb_stock"]),
			"piety_gain_bp": piety_gain,
			"notice_routed": n_routed,
		}

	# ---- Chronicle Plague Ward Relief (Cures Plague-Stricken Peasants for Piety & Chronicle Goodwill!) ----
	var cases_before := int(ab["plague_ward_cases"])
	if cases_before <= 0:
		return {"ok": false, "error": "plague_ward_already_clear"}
	ab["herb_stock"] = int(ab["herb_stock"]) - herbs_needed
	var capacity_cure := 12 + int(ab["physic_garden_level"]) * 6 + (int(ospec["triage_bonus_bp"]) / 500)
	var cured_peasants := mini(cases_before, capacity_cure)
	ab["plague_ward_cases"] = cases_before - cured_peasants
	ab["patients_cured_total"] = int(ab["patients_cured_total"]) + cured_peasants
	var gw_gain := cured_peasants * 95
	var p_gain := cured_peasants * 55
	ab["settlement_goodwill_bp"] = mini(BPS_SCALE, int(ab["settlement_goodwill_bp"]) + gw_gain)
	ab["piety_bp"] = mini(BPS_SCALE, int(ab["piety_bp"]) + p_gain)
	sl["piety_bp"] = mini(BPS_SCALE, int(sl["piety_bp"]) + p_gain)
	sl["reputation"] = clampi(int(sl["reputation"]) + 12, -100, 100)
	sl["cures_performed"] = int(sl["cures_performed"]) + cured_peasants

	var trec := {
		"triage_id": tid,
		"abbey_id": aid,
		"slot": slot,
		"target_kind": "plague_ward",
		"cured_peasants": cured_peasants,
		"remaining_cases": int(ab["plague_ward_cases"]),
		"herbs_consumed": herbs_needed,
		"goodwill_gain_bp": gw_gain,
		"piety_gain_bp": p_gain,
		"day": current_day,
	}
	triage_log.append(trec)
	var ev_kind := "PlagueEnded" if int(ab["plague_ward_cases"]) == 0 else "Heal"
	var n_routed := _emit_notice_event(slot, ev_kind, int(ab["settlement_id"]),
		"Hospitalier Ward of %s cured %d plague-stricken peasants (%d remaining); Chronicle goodwill surges!" % [
			String(ab["abbey_name"]), cured_peasants, int(ab["plague_ward_cases"])
		], true) if ev_kind == "PlagueEnded" else _emit_notice_deed(slot, "Heal", int(ab["settlement_id"]),
		"Hospitalier Ward of %s treated %d plague-stricken peasants." % [String(ab["abbey_name"]), cured_peasants])
	return {
		"ok": true,
		"triage_id": tid,
		"abbey_id": aid,
		"target_kind": "plague_ward",
		"cured_peasants": cured_peasants,
		"remaining_cases": int(ab["plague_ward_cases"]),
		"goodwill_gain_bp": gw_gain,
		"piety_gain_bp": p_gain,
		"abbey_herb_stock": int(ab["herb_stock"]),
		"notice_routed": n_routed,
	}


# ==============================================================================
# Command 5: 40-Day Right of Sanctuary Asylum Law (Live TrialSim Integration)
# ==============================================================================

func _cmd_sanctuary_action(slot: int, args: Dictionary) -> Dictionary:
	var aid := int(args["abbey_id"])
	if not abbeys.has(aid):
		return {"ok": false, "error": "unknown_abbey_id"}
	var action := String(args["action"]).strip_edges().to_lower()
	var ab: Dictionary = abbeys[aid]
	var sl: Dictionary = slots[slot]

	match action:
		"claim_sanctuary":
			if bool(sl["excommunicated"]):
				return {"ok": false, "error": "excommunicated_denied_sanctuary"}
			if bool(ab["interdict_active"]):
				return {"ok": false, "error": "abbey_under_interdict"}
			var bounty_cp := 0
			var is_wanted := false
			if trial_sim != null:
				var ts := trial_sim.get_slot_status(slot)
				bounty_cp = int(ts.get("bounty_cp", 0))
				is_wanted = bool(ts.get("wanted", false))
			else:
				bounty_cp = int(args.get("bounty_cp", 0))
				is_wanted = bounty_cp > 0
			if not is_wanted and bounty_cp <= 0:
				return {"ok": false, "error": "not_wanted_for_sanctuary"}

			var sseq := next_sanctuary_seq
			next_sanctuary_seq += 1
			var sid := _alloc_id64(SANCTUARY_ID_TAG, slot, sseq)
			var srec := {
				"sanctuary_id": sid,
				"slot": slot,
				"abbey_id": aid,
				"abbey_name": String(ab["abbey_name"]),
				"settlement_id": int(ab["settlement_id"]),
				"status": "sanctuary_granted",
				"inside_nave": true,
				"claimed_day": current_day,
				"expiry_day": current_day + SANCTUARY_MAX_DAYS,
				"days_remaining": SANCTUARY_MAX_DAYS,
				"bounty_at_claim_cp": bounty_cp,
				"jurisdiction": String(args.get("jurisdiction", "crown_watch")),
				"penance_paid_cp": 0,
				"violated": false,
			}
			sanctuaries[slot] = srec
			var active_arr: Array = ab["sanctuary_slots_active"]
			if not (slot in active_arr):
				active_arr.append(slot)
			sl["sanctuary_claims"] = int(sl["sanctuary_claims"]) + 1
			sanctuary_log.append({
				"sanctuary_id": sid, "slot": slot, "abbey_id": aid,
				"event": "sanctuary_granted", "day": current_day, "bounty_cp": bounty_cp,
			})
			var n_routed := _emit_notice_event(slot, "Rite", int(ab["settlement_id"]),
				"Sanctuary Granted! %s grasped the altar ring of %s (40-Day Asylum; Watch arrest halted)." % [
					String(sl["display_name"]), String(ab["abbey_name"])
				], true)
			return {
				"ok": true,
				"event_code": "sanctuary_granted",
				"sanctuary_id": sid,
				"abbey_id": aid,
				"days_remaining": SANCTUARY_MAX_DAYS,
				"bounty_cp": bounty_cp,
				"notice_routed": n_routed,
			}

		"pay_penance_redemption":
			if not sanctuaries.has(slot):
				return {"ok": false, "error": "no_active_sanctuary"}
			var srec: Dictionary = sanctuaries[slot]
			if int(srec["abbey_id"]) != aid:
				return {"ok": false, "error": "sanctuary_in_different_abbey"}
			if String(srec["status"]) != "sanctuary_granted" or not bool(srec["inside_nave"]):
				return {"ok": false, "error": "sanctuary_not_active"}

			var juris := String(srec["jurisdiction"])
			var bounty_due := int(srec["bounty_at_claim_cp"])
			if trial_sim != null:
				bounty_due = int(trial_sim.get_slot_status(slot).get("bounty_cp", 0))
			var total_due := bounty_due + PENANCE_ABBEY_TITHE_CP
			if int(sl["coin_cp"]) < total_due:
				return {"ok": false, "error": "insufficient_coin_for_penance", "needed_cp": total_due, "have_cp": int(sl["coin_cp"])}

			if trial_sim != null and bounty_due > 0:
				# Ensure TrialSim coin mirrors slot availability before exact bounty settlement
				if int(trial_sim.coin_by_slot.get(slot, 0)) < bounty_due:
					trial_sim.coin_by_slot[slot] = bounty_due
				var pay_r := trial_sim.pay_bounty(slot, bounty_due, juris, current_tick)
				if not bool(pay_r.get("ok", false)):
					return {"ok": false, "error": String(pay_r.get("error", "trial_bounty_settlement_failed"))}

			# Exact zero-drift copper accounting!
			sl["coin_cp"] = int(sl["coin_cp"]) - total_due
			sl["penance_paid_cp"] = int(sl["penance_paid_cp"]) + total_due
			ab["treasury_cp"] = int(ab["treasury_cp"]) + PENANCE_ABBEY_TITHE_CP
			total_penance_paid_cp += total_due

			srec["status"] = "redeemed_by_penance"
			srec["inside_nave"] = false
			srec["penance_paid_cp"] = total_due
			(ab["sanctuary_slots_active"] as Array).erase(slot)
			sl["piety_bp"] = mini(BPS_SCALE, int(sl["piety_bp"]) + 350)
			sanctuary_log.append({
				"sanctuary_id": int(srec["sanctuary_id"]), "slot": slot, "abbey_id": aid,
				"event": "redeemed_by_penance", "day": current_day, "paid_cp": total_due,
			})
			var n_routed := _emit_notice_event(slot, "Pardon", int(ab["settlement_id"]),
				"Penance Redemption complete at %s (%d cp restitution + %d cp abbey tithe); bounty cleared to 0!" % [
					String(ab["abbey_name"]), bounty_due, PENANCE_ABBEY_TITHE_CP
				], true)
			return {
				"ok": true,
				"event_code": "redeemed_by_penance",
				"abbey_id": aid,
				"bounty_settled_cp": bounty_due,
				"abbey_tithe_cp": PENANCE_ABBEY_TITHE_CP,
				"total_paid_cp": total_due,
				"remaining_bounty_cp": int(trial_sim.get_slot_status(slot).get("bounty_cp", 0)) if trial_sim != null else 0,
				"wanted": bool(trial_sim.get_slot_status(slot).get("wanted", false)) if trial_sim != null else false,
				"notice_routed": n_routed,
			}

		"abjure_realm":
			if not sanctuaries.has(slot):
				return {"ok": false, "error": "no_active_sanctuary"}
			var srec: Dictionary = sanctuaries[slot]
			if int(srec["abbey_id"]) != aid or String(srec["status"]) != "sanctuary_granted":
				return {"ok": false, "error": "sanctuary_not_active"}
			var juris := String(srec["jurisdiction"])
			srec["status"] = "abjured_realm"
			srec["inside_nave"] = false
			(ab["sanctuary_slots_active"] as Array).erase(slot)
			if trial_sim != null:
				var ex_arr: Array = trial_sim.exiled_factions_by_slot.get(slot, [])
				if not (juris in ex_arr):
					ex_arr.append(juris)
				trial_sim.exiled_factions_by_slot[slot] = ex_arr
			sanctuary_log.append({
				"sanctuary_id": int(srec["sanctuary_id"]), "slot": slot, "abbey_id": aid,
				"event": "abjured_realm", "day": current_day, "jurisdiction": juris,
			})
			var n_routed := _emit_notice_event(slot, "Exile", int(ab["settlement_id"]),
				"%s swore Abjuration of the Realm at %s, departing under safe-conduct cross." % [
					String(sl["display_name"]), String(ab["abbey_name"])
				], true)
			return {
				"ok": true,
				"event_code": "abjured_realm",
				"abbey_id": aid,
				"jurisdiction": juris,
				"notice_routed": n_routed,
			}

		"commit_sanctuary_violence":
			if not sanctuaries.has(slot):
				return {"ok": false, "error": "no_active_sanctuary"}
			var srec: Dictionary = sanctuaries[slot]
			if int(srec["abbey_id"]) != aid or String(srec["status"]) != "sanctuary_granted":
				return {"ok": false, "error": "sanctuary_not_active"}

			# Breaking the peace of Sanctuary -> IMMEDIATE REVOCATION + EXCOMMUNICATION + SACRILEGE CHARGE!
			srec["status"] = "sanctuary_violated"
			srec["inside_nave"] = false
			srec["violated"] = true
			srec["days_remaining"] = 0
			(ab["sanctuary_slots_active"] as Array).erase(slot)

			sl["excommunicated"] = true
			sl["sanctuary_violations"] = int(sl["sanctuary_violations"]) + 1
			sl["piety_bp"] = 0
			sl["reputation"] = clampi(int(sl["reputation"]) - 50, -100, 100)

			var new_bounty := int(srec["bounty_at_claim_cp"]) + 200
			if trial_sim != null:
				var cr := trial_sim.record_crime(slot, {
					"deed_kind": "Assault",
					"subtype": "sanctuary_violated_sacrilege",
					"faction_id": String(srec["jurisdiction"]),
					"bounty_delta": 200,
					"witness_ids": [9001, 9002],
					"tick": current_tick,
					"traced": true,
				})
				if bool(cr.get("ok", false)):
					new_bounty = int(cr["bounty_cp"])

			sanctuary_log.append({
				"sanctuary_id": int(srec["sanctuary_id"]), "slot": slot, "abbey_id": aid,
				"event": "sanctuary_violated", "day": current_day, "bounty_cp": new_bounty,
			})
			var n_desec := _emit_notice_deed(slot, "Desecrate", int(ab["settlement_id"]),
				"SANCTUARY VIOLATED! Bloodshed inside %s revoked asylum and invoked Excommunication!" % String(ab["abbey_name"]))
			var n_expel := _emit_notice_event(slot, "Expulsion", int(ab["settlement_id"]),
				"%s cast out of %s under Excommunication; Watch arrest immediately unblocked!" % [
					String(sl["display_name"]), String(ab["abbey_name"])
				], true)
			return {
				"ok": true,
				"event_code": "sanctuary_violated",
				"abbey_id": aid,
				"asylum_revoked": true,
				"excommunicated": true,
				"bounty_cp": new_bounty,
				"notice_desecrate": n_desec,
				"notice_expulsion": n_expel,
			}

		_:
			return {"ok": false, "error": "unknown_sanctuary_action:%s" % action}


## Evaluates a Watch arrest attempt against `slot` — strictly BLOCKED while sheltered in valid 40-day Sanctuary!
func attempt_watch_arrest(
	slot: int,
	jurisdiction: String = "crown_watch",
	judge_spec: Dictionary = {},
	witnesses: Array = []
) -> Dictionary:
	if not has_slot(slot):
		return {"ok": false, "error": "unregistered_slot"}
	if sanctuaries.has(slot):
		var srec: Dictionary = sanctuaries[slot]
		if String(srec["status"]) == "sanctuary_granted" and bool(srec["inside_nave"]) and int(srec["days_remaining"]) > 0:
			return {
				"ok": false,
				"arrested": false,
				"error": "blocked_by_sanctuary_asylum",
				"abbey_id": int(srec["abbey_id"]),
				"abbey_name": String(srec["abbey_name"]),
				"days_remaining": int(srec["days_remaining"]),
			}

	if trial_sim == null:
		return {"ok": true, "arrested": true, "trial_opened": false}
	var st := trial_sim.get_slot_status(slot)
	if not bool(st.get("wanted", false)) and int(st.get("bounty_cp", 0)) <= 0:
		return {"ok": false, "arrested": false, "error": "not_wanted"}

	var jspec := judge_spec if not judge_spec.is_empty() else {
		"judge_id": 7701,
		"name": "Magistrate Aldwin",
		"culture_id": "imperial",
		"strictness": 1.1,
		"corruptibility": 0.1,
	}
	var wits := witnesses if not witnesses.is_empty() else [
		{"witness_id": 9001, "name": "Watch Captain Gerek", "hops": 0, "confidence": 235, "distortion": 0, "credibility": 1.0},
	]
	var tr := trial_sim.begin_trial(slot, jurisdiction, jspec, wits, [], "arrested", current_tick)
	return {
		"ok": bool(tr.get("ok", false)),
		"arrested": bool(tr.get("ok", false)),
		"trial_opened": bool(tr.get("ok", false)),
		"trial_result": tr,
		"error": String(tr.get("error", "")),
	}


# ==============================================================================
# Daily Advancement: Pilgrimage Traffic, Alms Accounting, Cask Aging & Sanctuary Clocks
# ==============================================================================

@warning_ignore("integer_division")
func advance_days(days: int) -> Dictionary:
	if days <= 0:
		return {"ok": false, "error": "days_must_be_positive"}

	var total_pilgrims := 0
	var total_alms := 0
	var expired_sanctuaries: Array[int] = []

	for _d in range(days):
		current_day += 1
		current_tick += TICKS_PER_DAY
		_sync_season_from_day()

		# 1. Age monastic casks (synced with CulinaryBrewingSim!)
		if culinary_sim != null:
			culinary_sim.advance_days(1)
		for cid: int in _sorted_int_keys(monastic_casks):
			var crec: Dictionary = monastic_casks[cid]
			if not bool(crec["bottled"]):
				crec["aged_days"] = int(crec["aged_days"]) + 1
				_recompute_monastic_cask(crec)

		# 2. Tick 40-day Sanctuary clocks
		for sl_k: int in _sorted_int_keys(sanctuaries):
			var srec: Dictionary = sanctuaries[sl_k]
			if String(srec["status"]) == "sanctuary_granted":
				var rem := int(srec["days_remaining"]) - 1
				srec["days_remaining"] = maxi(0, rem)
				if rem <= 0:
					srec["status"] = "sanctuary_expired"
					srec["inside_nave"] = false
					var ab_id := int(srec["abbey_id"])
					if abbeys.has(ab_id):
						((abbeys[ab_id] as Dictionary)["sanctuary_slots_active"] as Array).erase(sl_k)
					expired_sanctuaries.append(sl_k)

		# 3. Compute deterministic daily Pilgrim Arrivals, Alms (`0 cp` drift!) & Tavern Spillover per Abbey!
		var feast_bonus := int((FEAST_CALENDAR[current_season] as Dictionary)["bonus_bp"]) if feast_season_active else 0
		for aid: int in _sorted_int_keys(abbeys):
			var ab: Dictionary = abbeys[aid]
			var mult_bp := compute_abbey_pilgrim_mult_bp(ab, feast_bonus)
			var base_p := int(ab["pilgrim_daily_base"])
			var arrived := maxi(1, (base_p * mult_bp) / BPS_SCALE)
			var alms_cp := arrived * ALMS_PER_PILGRIM_CP
			var tavern_cp := arrived * TAVERN_SPILLOVER_PER_PILGRIM_CP

			var pslot := int(ab["patron_slot"])
			var patron_share := 0
			if pslot >= 0 and slots.has(pslot) and not bool(ab["interdict_active"]):
				patron_share = (alms_cp * PATRON_ALMS_SHARE_BP) / BPS_SCALE
				var psl: Dictionary = slots[pslot]
				psl["coin_cp"] = int(psl["coin_cp"]) + patron_share
				psl["alms_received_cp"] = int(psl["alms_received_cp"]) + patron_share
			var abbey_share := alms_cp - patron_share

			ab["treasury_cp"] = int(ab["treasury_cp"]) + abbey_share
			ab["alms_lifetime_cp"] = int(ab["alms_lifetime_cp"]) + alms_cp
			ab["tavern_spillover_cp"] = int(ab["tavern_spillover_cp"]) + tavern_cp
			ab["pilgrim_last_day"] = arrived
			ab["pilgrims_total"] = int(ab["pilgrims_total"]) + arrived
			total_pilgrims += arrived
			total_alms += alms_cp
			total_alms_collected_cp += alms_cp

			# Update pilgrim roads terminating at this abbey
			for rd: Dictionary in pilgrim_roads:
				if int(rd["to_abbey_id"]) == aid or int(rd["from_abbey_id"]) == aid:
					rd["annual_pilgrims"] = int(rd["annual_pilgrims"]) + (arrived / 2)

	pilgrimage_log.append({
		"day": current_day,
		"season": current_season,
		"days_stepped": days,
		"pilgrims": total_pilgrims,
		"alms_cp": total_alms,
	})
	return {
		"ok": true,
		"current_day": current_day,
		"current_season": current_season,
		"total_pilgrims": total_pilgrims,
		"total_alms_cp": total_alms,
		"expired_sanctuaries": expired_sanctuaries,
	}


@warning_ignore("integer_division")
func compute_abbey_pilgrim_mult_bp(ab: Dictionary, feast_bonus_bp: int = 0) -> int:
	if bool(ab["interdict_active"]):
		return INTERDICT_COLLAPSE_MULT_BP
	var mult := BASE_PILGRIM_MULT_BP
	var rrec_id := int(ab["relic_record_id"])
	if rrec_id != 0 and relics.has(rrec_id):
		var rec: Dictionary = relics[rrec_id]
		if String(rec["status"]) == "enshrined_authentic" or String(rec["status"]) == "canonized_authentic":
			mult = AUTHENTIC_RELIC_MULT_BP
		elif String(rec["status"]) == "enshrined_unverified":
			mult = FORGED_RELIC_TEMP_MULT_BP
	var ospec: Dictionary = MONASTIC_ORDERS[String(ab["order_id"])]
	mult = (mult * (BPS_SCALE + int(ospec["pilgrim_bonus_bp"]))) / BPS_SCALE
	if feast_bonus_bp > 0:
		mult = (mult * (BPS_SCALE + feast_bonus_bp)) / BPS_SCALE
	if int(ab["brewhouse_vintages_ready"]) > 0:
		mult = (mult * (BPS_SCALE + BREWHOUSE_HOSPITALITY_BONUS_BP)) / BPS_SCALE
	return mult


@warning_ignore("integer_division")
func _recompute_monastic_cask(crec: Dictionary) -> void:
	var d := int(crec["aged_days"])
	var stage := "new"
	var mult_bp := 10000
	if d >= 180:
		stage = "reserve"
		mult_bp = 32000
	elif d >= 60:
		stage = "vintage"
		mult_bp = 21000
	elif d >= 14:
		stage = "seasoned"
		mult_bp = 14500
	crec["stage"] = stage
	crec["current_value_cp"] = (int(crec["base_value_cp"]) * mult_bp) / BPS_SCALE


## Verifies exact zero-drift integer copper accounting across all abbeys and player slots!
func audit_copper_accounting() -> Dictionary:
	var sum_abbey_alms := 0
	var sum_abbey_cellar := 0
	for aid: int in _sorted_int_keys(abbeys):
		var ab: Dictionary = abbeys[aid]
		sum_abbey_alms += int(ab["alms_lifetime_cp"])
		sum_abbey_cellar += int(ab["cellar_revenue_cp"])
	var sum_slot_endow := 0
	var sum_slot_cellar := 0
	var sum_slot_penance := 0
	for sl: int in _sorted_int_keys(slots):
		var s: Dictionary = slots[sl]
		sum_slot_endow += int(s["endowments_paid_cp"])
		sum_slot_cellar += int(s["cellar_earned_cp"])
		sum_slot_penance += int(s["penance_paid_cp"])
	var alms_drift := absi(sum_abbey_alms - total_alms_collected_cp)
	var endow_drift := absi(sum_slot_endow - total_endowments_cp)
	var cellar_drift := absi((sum_abbey_cellar + sum_slot_cellar) - total_cellar_sales_cp)
	var penance_drift := absi(sum_slot_penance - total_penance_paid_cp)
	var total_drift := alms_drift + endow_drift + cellar_drift + penance_drift
	return {
		"ok": total_drift == 0,
		"total_drift_cp": total_drift,
		"alms_drift_cp": alms_drift,
		"endow_drift_cp": endow_drift,
		"cellar_drift_cp": cellar_drift,
		"penance_drift_cp": penance_drift,
		"total_alms_cp": total_alms_collected_cp,
		"total_endowments_cp": total_endowments_cp,
		"total_cellar_sales_cp": total_cellar_sales_cp,
		"total_penance_paid_cp": total_penance_paid_cp,
	}


# ==============================================================================
# ItemLedger $i64 Minting & NoticeFeed Helpers
# ==============================================================================

func _mint_authentic_saints_relic_item(slot: int, ab: Dictionary, display_name: String) -> int:
	if item_ledger == null or not item_ledger.is_slot_active(slot):
		return 0
	var sl: Dictionary = slots[slot]
	var ldst: Dictionary = item_ledger.slot_state(slot)
	var ledger_item_id: int = item_ledger._alloc_item_id(slot)
	var loot_row := {
		"display_name": display_name,
		"abbey_id": int(ab["abbey_id"]),
		"construction": "con.gilt_chasse",
		"material": "gold",
		"tags": ["monastery", "relic", "saints_relic", "authentic"],
		"uses": ["pilgrimage", "reliquary"],
		"doc": "Authenticated promoted Saint's Relic enshrined at %s under %s." % [
			String(ab["abbey_name"]), orthodox_faith_name
		],
		"value": 1200.0,
	}
	var item := ItemModel.create_loot_unique(ledger_item_id, "monastic_saints_relic", loot_row, {
		"world_seed": world_seed,
		"maker_id": int(sl["person_id"]),
		"maker_name": String(sl["display_name"]),
		"origin_settlement": String(ab["settlement_name"]),
		"display_name": display_name,
		"weight_kg": 4.2,
		"volume_l": 3.0,
		"year": current_year,
		"tick": maxi(current_tick, item_ledger.current_tick),
		"owner_of_record": int(sl["person_id"]),
		"holder_id": int(sl["person_id"]),
		"looter_name": String(sl["display_name"]),
		"found_place": String(ab["abbey_name"]),
	})
	item.promote(
		"canonized_saints_relic",
		maxi(current_tick, item_ledger.current_tick),
		current_year,
		int(sl["person_id"]),
		String(sl["display_name"]),
		String(ab["abbey_name"])
	)
	(ldst["items"] as Dictionary)[ledger_item_id] = item
	item_ledger._track_promotion(ldst, ledger_item_id)
	item_ledger._recompute_encumbrance(ldst)
	return ledger_item_id


func _mint_monastic_vintage_item(slot: int, ab: Dictionary, crec: Dictionary) -> int:
	if item_ledger == null or not item_ledger.is_slot_active(slot):
		return 0
	var sl: Dictionary = slots[slot]
	var ldst: Dictionary = item_ledger.slot_state(slot)
	var ledger_item_id: int = item_ledger._alloc_item_id(slot)
	var label := "%s (%s, %dd) — %s" % [
		String(crec["brew_name"]), String(crec["stage"]).capitalize(), int(crec["aged_days"]), String(ab["abbey_name"])
	]
	var loot_row := {
		"display_name": label,
		"abbey_id": int(ab["abbey_id"]),
		"construction": "con.flagon",
		"material": "terracotta",
		"tags": ["monastery", "brewhouse", "vintage", String(crec["brew_style"])],
		"uses": ["hospitality", "trade"],
		"doc": "Aged monastic cellar vintage bottled at %s." % String(ab["abbey_name"]),
		"value": float(int(crec["current_value_cp"])),
	}
	var item := ItemModel.create_loot_unique(ledger_item_id, "monastic_vintage_flagon", loot_row, {
		"world_seed": world_seed,
		"maker_id": int(sl["person_id"]),
		"maker_name": String(sl["display_name"]),
		"origin_settlement": String(ab["settlement_name"]),
		"display_name": label,
		"weight_kg": 1.6,
		"volume_l": 1.5,
		"year": current_year,
		"tick": maxi(current_tick, item_ledger.current_tick),
		"owner_of_record": int(sl["person_id"]),
		"holder_id": int(sl["person_id"]),
		"looter_name": String(sl["display_name"]),
		"found_place": String(ab["abbey_name"]),
	})
	item.promote(
		"abbey_cellar_vintage",
		maxi(current_tick, item_ledger.current_tick),
		current_year,
		int(sl["person_id"]),
		String(sl["display_name"]),
		String(ab["abbey_name"])
	)
	(ldst["items"] as Dictionary)[ledger_item_id] = item
	item_ledger._track_promotion(ldst, ledger_item_id)
	item_ledger._recompute_encumbrance(ldst)
	return ledger_item_id


func _emit_notice_event(slot: int, event_kind: String, settlement_id: int, text: String, player_caused: bool) -> String:
	if notice_feed == null or not notice_feed.has_slot(slot):
		return "no_feed"
	_notice_seq += 1
	var res := notice_feed.push_event(slot, event_kind, {
		"event_id": (0x4A << 56) | _notice_seq,
		"settlement_id": settlement_id,
		"player_settlement_id": settlement_id,
		"in_settlement": true,
		"tick": current_tick,
		"now_ms": (current_tick + _notice_seq * 6) * 1000,
		"importance": 0.85,
		"player_caused": player_caused,
		"is_actor": true,
		"toast_when_override": true,
		"text": text,
	})
	return String(res.get("routed", "failed"))


func _emit_notice_deed(slot: int, deed_kind: String, settlement_id: int, text: String) -> String:
	if notice_feed == null or not notice_feed.has_slot(slot):
		return "no_feed"
	_notice_seq += 1
	var res := notice_feed.push_deed(slot, deed_kind, {
		"event_id": (0x4B << 56) | _notice_seq,
		"settlement_id": settlement_id,
		"player_settlement_id": settlement_id,
		"in_settlement": true,
		"tick": current_tick,
		"now_ms": (current_tick + _notice_seq * 6) * 1000,
		"importance": 0.82,
		"player_caused": true,
		"is_actor": true,
		"witnessed": true,
		"acted_on": true,
		"toast_when_override": true,
		"text": text,
	})
	return String(res.get("routed", "failed"))


# ==============================================================================
# Deterministic Hashing & Lossless `$i64` Persistence (Format-3 `.rlmsav`)
# ==============================================================================

func state_hash() -> String:
	return RealmRng.hash_variant(export_state_dict(false))


## Lossless `$i64`-safe state export (ZERO var_to_bytes, ZERO to_dict/from_dict).
func export_state_dict(include_checksum := true) -> Dictionary:
	var realms_out: Array = []
	for rid: int in _sorted_int_keys(realms):
		realms_out.append((realms[rid] as Dictionary).duplicate(true))

	var abbeys_out: Array = []
	for aid: int in _sorted_int_keys(abbeys):
		abbeys_out.append((abbeys[aid] as Dictionary).duplicate(true))

	var relics_out: Array = []
	for rid: int in _sorted_int_keys(relics):
		relics_out.append((relics[rid] as Dictionary).duplicate(true))

	var casks_out: Array = []
	for cid: int in _sorted_int_keys(monastic_casks):
		casks_out.append((monastic_casks[cid] as Dictionary).duplicate(true))

	var slots_out: Dictionary = {}
	for sl: int in _sorted_int_keys(slots):
		slots_out[str(sl)] = (slots[sl] as Dictionary).duplicate(true)

	var sanct_out: Dictionary = {}
	for sl: int in _sorted_int_keys(sanctuaries):
		sanct_out[str(sl)] = (sanctuaries[sl] as Dictionary).duplicate(true)

	var body := {
		"format": SCHEMA_FORMAT,
		"schema_version": SCHEMA_VERSION,
		"world_seed": world_seed,
		"current_tick": current_tick,
		"current_day": current_day,
		"current_year": current_year,
		"current_season": current_season,
		"feast_season_active": feast_season_active,
		"chronicle_bound": chronicle_bound,
		"chronicle_state_hash": chronicle_state_hash,
		"orthodox_faith_id": orthodox_faith_id,
		"orthodox_faith_name": orthodox_faith_name,
		"next_abbey_seq": next_abbey_seq,
		"next_relic_seq": next_relic_seq,
		"next_cask_seq": next_cask_seq,
		"next_triage_seq": next_triage_seq,
		"next_sanctuary_seq": next_sanctuary_seq,
		"next_audit_seq": next_audit_seq,
		"notice_seq": _notice_seq,
		"total_endowments_cp": total_endowments_cp,
		"total_alms_collected_cp": total_alms_collected_cp,
		"total_cellar_sales_cp": total_cellar_sales_cp,
		"total_penance_paid_cp": total_penance_paid_cp,
		"realms": realms_out,
		"abbeys": abbeys_out,
		"pilgrim_roads": pilgrim_roads.duplicate(true),
		"slots": slots_out,
		"relics": relics_out,
		"monastic_casks": casks_out,
		"sanctuaries": sanct_out,
		"audit_log": audit_log.duplicate(true),
		"triage_log": triage_log.duplicate(true),
		"sanctuary_log": sanctuary_log.duplicate(true),
		"pilgrimage_log": pilgrimage_log.duplicate(true),
		"command_history": command_history.duplicate(true),
	}
	if include_checksum:
		body["checksum_sha256"] = RealmRng.hash_variant(body)
	return body


## Atomically restores `MonasticAbbeySim` state from `export_state_dict()`, rejecting tampered snapshots!
func import_state_dict(snap: Variant, require_checksum := true) -> Dictionary:
	if not (snap is Dictionary):
		return {"ok": false, "error": "snapshot_not_dict"}
	var d: Dictionary = (snap as Dictionary).duplicate(true)
	if String(d.get("format", "")) != SCHEMA_FORMAT:
		return {"ok": false, "error": "invalid_monastic_format"}
	if int(d.get("schema_version", -1)) != SCHEMA_VERSION:
		return {"ok": false, "error": "unsupported_schema_version"}

	if require_checksum:
		var got_chk: Variant = d.get("checksum_sha256", null)
		if not (got_chk is String):
			return {"ok": false, "error": "missing_checksum"}
		var no_chk := d.duplicate(true)
		no_chk.erase("checksum_sha256")
		if String(got_chk) != RealmRng.hash_variant(no_chk):
			return {"ok": false, "error": "checksum_mismatch"}

	if not (d.get("abbeys") is Array) or not (d.get("slots") is Dictionary):
		return {"ok": false, "error": "missing_required_tables"}

	var new_realms: Dictionary = {}
	for rv in (d.get("realms", []) as Array):
		if rv is Dictionary:
			var rd: Dictionary = (rv as Dictionary).duplicate(true)
			new_realms[int(rd["id"])] = rd

	var new_abbeys: Dictionary = {}
	for av in (d["abbeys"] as Array):
		if not (av is Dictionary):
			return {"ok": false, "error": "invalid_abbey_row"}
		var ad: Dictionary = (av as Dictionary).duplicate(true)
		new_abbeys[int(ad["abbey_id"])] = ad

	var new_relics: Dictionary = {}
	for rv in (d.get("relics", []) as Array):
		if rv is Dictionary:
			var rrd: Dictionary = (rv as Dictionary).duplicate(true)
			new_relics[int(rrd["relic_record_id"])] = rrd

	var new_casks: Dictionary = {}
	for cv in (d.get("monastic_casks", []) as Array):
		if cv is Dictionary:
			var cd: Dictionary = (cv as Dictionary).duplicate(true)
			new_casks[int(cd["cask_record_id"])] = cd

	var new_slots: Dictionary = {}
	for sk in (d["slots"] as Dictionary).keys():
		var sks := String(sk).strip_edges()
		if not sks.is_valid_int():
			return {"ok": false, "error": "invalid_slot_key:%s" % sks}
		var sl_i := sks.to_int()
		if not is_valid_slot(sl_i):
			return {"ok": false, "error": "slot_out_of_range:%d" % sl_i}
		var sv: Variant = (d["slots"] as Dictionary)[sk]
		if not (sv is Dictionary):
			return {"ok": false, "error": "invalid_slot_record:%d" % sl_i}
		new_slots[sl_i] = (sv as Dictionary).duplicate(true)

	var new_sanct: Dictionary = {}
	if d.get("sanctuaries") is Dictionary:
		for sk in (d["sanctuaries"] as Dictionary).keys():
			var sks := String(sk).strip_edges()
			if sks.is_valid_int() and ((d["sanctuaries"] as Dictionary)[sk] is Dictionary):
				new_sanct[sks.to_int()] = ((d["sanctuaries"] as Dictionary)[sk] as Dictionary).duplicate(true)

	# Atomic commit
	world_seed = int(d.get("world_seed", 1))
	current_tick = maxi(0, int(d.get("current_tick", 0)))
	current_day = maxi(1, int(d.get("current_day", 1)))
	current_year = maxi(1, int(d.get("current_year", 104)))
	current_season = String(d.get("current_season", "Spring"))
	feast_season_active = bool(d.get("feast_season_active", true))
	chronicle_bound = bool(d.get("chronicle_bound", false))
	chronicle_state_hash = String(d.get("chronicle_state_hash", ""))
	orthodox_faith_id = int(d.get("orthodox_faith_id", 0))
	orthodox_faith_name = String(d.get("orthodox_faith_name", "Orthodox Cloister Communion"))
	next_abbey_seq = maxi(1, int(d.get("next_abbey_seq", 1)))
	next_relic_seq = maxi(1, int(d.get("next_relic_seq", 1)))
	next_cask_seq = maxi(1, int(d.get("next_cask_seq", 1)))
	next_triage_seq = maxi(1, int(d.get("next_triage_seq", 1)))
	next_sanctuary_seq = maxi(1, int(d.get("next_sanctuary_seq", 1)))
	next_audit_seq = maxi(1, int(d.get("next_audit_seq", 1)))
	_notice_seq = maxi(1, int(d.get("notice_seq", 1)))
	total_endowments_cp = int(d.get("total_endowments_cp", 0))
	total_alms_collected_cp = int(d.get("total_alms_collected_cp", 0))
	total_cellar_sales_cp = int(d.get("total_cellar_sales_cp", 0))
	total_penance_paid_cp = int(d.get("total_penance_paid_cp", 0))
	realms = new_realms
	abbeys = new_abbeys
	pilgrim_roads = _copy_dict_array(d.get("pilgrim_roads", []))
	slots = new_slots
	relics = new_relics
	monastic_casks = new_casks
	sanctuaries = new_sanct
	audit_log = _copy_dict_array(d.get("audit_log", []))
	triage_log = _copy_dict_array(d.get("triage_log", []))
	sanctuary_log = _copy_dict_array(d.get("sanctuary_log", []))
	pilgrimage_log = _copy_dict_array(d.get("pilgrimage_log", []))
	command_history = _copy_dict_array(d.get("command_history", []))
	return {"ok": true, "state_hash": state_hash()}


static func _copy_dict_array(raw: Variant) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if raw is Array:
		for item in (raw as Array):
			if item is Dictionary:
				out.append((item as Dictionary).duplicate(true))
	return out


## Packs this `MonasticAbbeySim` into a canonical `SaveGame` Format-3 `.rlmsav` binary envelope
## (`KNOB`, `PSLT`, `ECON` mixed sectioned chunk with shared section 255 + per-slot sections, `END_`).
func pack_format3_envelope(slot_list: Array = [0, 1]) -> Dictionary:
	var slots_clean: Array[int] = []
	var src: Array = slot_list if not slot_list.is_empty() else active_slots()
	for sv: Variant in src:
		var si := int(sv)
		if is_valid_slot(si) and not (si in slots_clean):
			slots_clean.append(si)
	slots_clean.sort()
	if slots_clean.is_empty():
		slots_clean.append(0)

	var max_slot := slots_clean[-1]
	var header := {
		"world_seed": world_seed,
		"tick": current_tick,
		"theme_id": "fantasy",
		"registry_hash": RealmRng.hash_string(SCHEMA_FORMAT),
		"game_build": "realmgdx-monastic-abbeys",
		"schema_version": SCHEMA_VERSION,
		"knob_table": "default",
		"journal_cursor": command_history.size(),
		"player_slot_count": max_slot + 1,
		"state_hash": RealmRng.hash_string(state_hash()),
		"save_kind": SaveGame.SAVE_KIND_MANUAL,
		"label": "monastic_abbeys_state",
	}

	var econ_sections: Array = []
	econ_sections.append(SaveGame.slot_section(SaveGame.SHARED_SECTION, export_state_dict(true), 1))
	for s: int in slots_clean:
		econ_sections.append(SaveGame.slot_section(s, get_slot_state(s), 1))

	var chunks: Array = [
		SaveGame.make_chunk("KNOB", PackedByteArray(), 2, SaveGame.F_CONTRACT),
		SaveGame.make_chunk("PSLT", SaveGame.pslt_payload(slots_clean), 1, SaveGame.F_CONTRACT),
		SaveGame.make_sectioned_chunk("ECON", econ_sections, 1, SaveGame.F_OPTIONAL),
	]
	return SaveGame.build_envelope(header, chunks)


## Unpacks & restores a `MonasticAbbeySim` from a `SaveGame` Format-3 `.rlmsav` binary envelope.
static func unpack_format3_envelope(bytes: PackedByteArray) -> Dictionary:
	var read_res := SaveGame.read_envelope(bytes)
	if not bool(read_res.get("ok", false)):
		return {
			"ok": false,
			"error": String(read_res.get("error", "read_envelope_failed")),
			"code": String(read_res.get("code", "")),
		}
	var env: Dictionary = read_res["envelope"]
	var by_tag: Dictionary = env.get("chunks_by_tag", {})
	if not by_tag.has("ECON"):
		return {"ok": false, "error": "missing_ECON_chunk"}
	var econ_ch: Dictionary = by_tag["ECON"]
	var decoded: Dictionary = econ_ch.get("decoded_sections", {})
	var shared_key := str(SaveGame.SHARED_SECTION)
	if not decoded.has(shared_key):
		return {"ok": false, "error": "missing_ECON_shared_section_255"}

	var shared_dict: Variant = decoded[shared_key]
	var wseed := int((shared_dict as Dictionary).get("world_seed", 1)) if (shared_dict is Dictionary) else 1
	var sim := MonasticAbbeySim.new(wseed)
	var imp := sim.import_state_dict(shared_dict, true)
	if not bool(imp.get("ok", false)):
		return {"ok": false, "error": String(imp.get("error", "import_failed"))}
	return {
		"ok": true,
		"sim": sim,
		"state_hash": sim.state_hash(),
		"header": env.get("header", {}),
		"chunks_by_tag": by_tag,
	}
