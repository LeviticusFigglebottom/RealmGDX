class_name ArcaneAcademySim
extends RefCounted
## Authoritative Pure Fixed-Point Integer Engine for Arcane Academies, Ley-Line Conjunctions,
## Runic Estate/City Wards & Forbidden Grimoires natively inside `game/magic/academy/`.
##
## Built strictly on canonical Step 0 `RealmRng`, `CommandOps`, `GameCommand`, `NoticeFeed`,
## `SaveGame` Format-3 `.rlmsav`, plus live cross-system bridges:
##   - Live C++ `Chronicle` GDExtension (Collegium seats, ancient stone ley-nodes & temple provinces)
##   - `AstronomyOmensSim` (Full Moon / Solar Eclipse / Blood Moon ley-resonance +2000..+4000 bp & backlash risk)
##   - Live C++ `MatterSim` via `M9SpellComposer.MatterArena` (solar brazier flare >= 600°C vs frost-ward < 0°C quench)
##   - `WeatherClimateSim` (Tempest-Calling / Drought-Breaking ritual shifting live regional weather + NoticeFeed)
##   - `ItemLedger` / `ItemModel` (promoted `$i64` Runic Wardstones & Bound Forbidden Grimoires with real charge decay)
##   - `ReligionMythsSim` & `LibraryPressSim` (orthodox heresy warrants, Inquisition tribunals & Index of Forbidden Books)
##   - `HeraldryGenerator` (Collegium coats of arms for all 4 Arcane Colleges)
##
## Strictly MULTIPLAYER_READY: ZERO player singletons, ZERO raw RNG, ZERO raw keys, ZERO `var_to_bytes`,
## ZERO `to_dict`/`from_dict` (uses `export_state_dict()` / `import_state_dict()`).

const SCHEMA_FORMAT := "realm-arcane-academy-sim/1"
const SCHEMA_VERSION := 1
const BPS_SCALE := 10000
const MAX_SLOT := 254
const TICKS_PER_DAY := 1440

## 4-Rank Arcane Collegium Ladder (strictly ordered integer indices)
const RANK_INITIATE := 0
const RANK_ACOLYTE := 1
const RANK_MAGISTER := 2
const RANK_ARCHMAGE := 3

const RANK_NAMES: Array[String] = [
	"INITIATE",
	"ACOLYTE",
	"MAGISTER",
	"ARCHMAGE",
]

const RANK_MASTERY_REQ := [0, 100, 260, 500]
const RANK_STIPEND_CP := [120, 260, 480, 900]

## Ley-Line Physics & Celestial Conjunction Constants (pure fixed-point bp)
const LEY_MAX_FLUX_BPS := 10000
const LEY_DEAD_ZONE_THRESHOLD_BPS := 1500
const LEY_RECOVERY_THRESHOLD_BPS := 2500
const LEY_NATURAL_RECHARGE_PER_DAY_BPS := 850

const CONJUNCTION_FULL_MOON_POTENCY_BPS := 2000
const CONJUNCTION_SOLAR_ECLIPSE_POTENCY_BPS := 3200
const CONJUNCTION_BLOOD_MOON_POTENCY_BPS := 4000
const CONJUNCTION_COMET_POTENCY_BPS := 1000

const CONJUNCTION_FULL_MOON_BACKLASH_BPS := 1800
const CONJUNCTION_SOLAR_ECLIPSE_BACKLASH_BPS := 3400
const CONJUNCTION_BLOOD_MOON_BACKLASH_BPS := 4200
const CONJUNCTION_COMET_BACKLASH_BPS := 1200

const WARD_LEY_DRAIN_BPS := 2400
const TEMPEST_LEY_DRAIN_BPS := 3800
const THERMAL_LEY_DRAIN_BPS := 1800
const FORBIDDEN_LEY_DRAIN_BPS := 2600

const WARDSTONE_MAX_CHARGES := 5
const GRIMOIRE_MAX_CHARGES := 4
const PREVALENCE_SCALE := {
	"none": 0.0,
	"rare": 0.35,
	"common": 1.0,
	"everywhere": 2.0,
}

## High-bit positive 64-bit ID tags (> 2^53) exercising lossless `$i64` encoding in Format-3 `.rlmsav`.
const COLLEGE_ID_TAG  := 0x21 << 56
const LEY_NODE_ID_TAG := 0x22 << 56
const WARD_ID_TAG     := 0x23 << 56
const GRIMOIRE_ID_TAG := 0x24 << 56
const RITUAL_ID_TAG   := 0x25 << 56
const WARRANT_ID_TAG  := 0x26 << 56

## 5 Slot-Scoped Canonical CommandOps
const ACADEMY_COMMANDS := [
	[&"academy_defend_thesis", CommandOps.Route.SIM, ["college_id", "thesis_title"], {"college_id": TYPE_STRING, "thesis_title": TYPE_STRING}],
	[&"academy_cast_city_ward", CommandOps.Route.SIM, ["settlement_id", "ley_node_id"], {"settlement_id": TYPE_INT, "ley_node_id": TYPE_INT}],
	[&"academy_cast_tempest_rain", CommandOps.Route.SIM, ["settlement_id", "ley_node_id"], {"settlement_id": TYPE_INT, "ley_node_id": TYPE_INT}],
	[&"academy_cast_thermal_rite", CommandOps.Route.SIM, ["ley_node_id", "mode"], {"ley_node_id": TYPE_INT, "mode": TYPE_STRING}],
	[&"academy_cast_forbidden_grimoire", CommandOps.Route.SIM, ["ley_node_id", "grimoire_title", "shielded"], {"ley_node_id": TYPE_INT, "grimoire_title": TYPE_STRING, "shielded": TYPE_BOOL}],
]

const COLLEGE_ORDER: Array[String] = [
	"order_brass_orrery",
	"ward_weavers_hearth",
	"aetheric_cartographers",
	"sunken_cloister_salt",
]

const COLLEGE_CATALOG := {
	"order_brass_orrery": {
		"key": "order_brass_orrery",
		"name": "Order of the Brass Orrery",
		"specialty": "Celestial Ephemeris & Solar Pyromancy",
		"motto": "As Above in Brass, So Below in Flame",
		"diorama_id": "collegium_orrery_lectern",
		"division": "per_fess",
		"field_primary": "azure",
		"field_secondary": "sable",
		"charge": "star",
		"charge_tincture": "or",
		"orthodox_sanctioned": true,
	},
	"ward_weavers_hearth": {
		"key": "ward_weavers_hearth",
		"name": "Ward-Weavers of the Hearth",
		"specialty": "Runic City Wards & Cryomantic Containment",
		"motto": "Stone Remembered, Gate Unbroken",
		"diorama_id": "runic_ward_brazier_gate",
		"division": "per_pale",
		"field_primary": "azure",
		"field_secondary": "gules",
		"charge": "tower",
		"charge_tincture": "or",
		"orthodox_sanctioned": true,
	},
	"aetheric_cartographers": {
		"key": "aetheric_cartographers",
		"name": "Aetheric Cartographers",
		"specialty": "Ley-Line Triangulation & Tempest Shaping",
		"motto": "Measure the Vein, Command the Sky",
		"diorama_id": "leyline_stone_ritual_circle",
		"division": "chevron",
		"field_primary": "vert",
		"field_secondary": "or",
		"charge": "wave",
		"charge_tincture": "argent",
		"orthodox_sanctioned": true,
	},
	"sunken_cloister_salt": {
		"key": "sunken_cloister_salt",
		"name": "Sunken Cloister of Salt",
		"specialty": "Sealed Vaults, Salt Circles & Forbidden Lore",
		"motto": "What Lies Bound in Salt Shall Not Wake",
		"diorama_id": "forbidden_grimoire_scriptorium",
		"division": "plain",
		"field_primary": "purpure",
		"field_secondary": "sable",
		"charge": "crescent",
		"charge_tincture": "argent",
		"orthodox_sanctioned": false,
	},
}

const FALLBACK_SETTLEMENTS := [
	{"id": 2001, "name": "Harrow Ford",  "owner": 201, "population": 1650, "coastal": false, "biome": "temperate_meadow"},
	{"id": 2002, "name": "Oakhaven",     "owner": 201, "population": 1320, "coastal": false, "biome": "karst"},
	{"id": 2003, "name": "Saltmere",     "owner": 202, "population": 1480, "coastal": true,  "biome": "coastal_cliffs"},
	{"id": 2004, "name": "Cinderkeep",   "owner": 202, "population": 1190, "coastal": false, "biome": "highland_moor"},
	{"id": 2005, "name": "Ashcombe",     "owner": 203, "population": 980,  "coastal": false, "biome": "temperate_meadow"},
	{"id": 2006, "name": "Brinewatch",   "owner": 203, "population": 1110, "coastal": true,  "biome": "coastal_cliffs"},
]

const FALLBACK_REALMS := [
	{"id": 201, "name": "Kingdom of Valenmere", "alive": true},
	{"id": 202, "name": "High March of Saltmere", "alive": true},
	{"id": 203, "name": "Duchy of Ashcombe", "alive": true},
]

# ==============================================================================
# Authoritative Pure Fixed-Point Integer State (Losslessly Persisted)
# ==============================================================================

var world_seed: int = 777777777777777
var current_tick: int = 1440 * 14
var current_year: int = 104
var chronicle_bound: bool = false
var chronicle_state_hash: String = ""

var settlements: Dictionary = {}        # int settlement_id -> Dictionary (hazards, wards, weather)
var realms: Dictionary = {}             # int realm_id -> Dictionary
var colleges: Dictionary = {}           # String college_key -> Dictionary (anchored to Chronicle seat)
var ley_nodes: Dictionary = {}          # int ley_node_id ($i64) -> Dictionary
var wardstones: Dictionary = {}         # int wardstone_id ($i64) -> Dictionary
var grimoires: Dictionary = {}          # int grimoire_id ($i64) -> Dictionary
var ritual_log: Array[Dictionary] = []
var heresy_warrants: Array[Dictionary] = []
var weather_bulletins: Array[Dictionary] = []
var command_history: Array[Dictionary] = []

var slots: Dictionary = {}              # int player_slot (0..254) -> strictly isolated caster state

var next_ley_seq: int = 1
var next_ward_seq: int = 1
var next_grimoire_seq: int = 1
var next_ritual_seq: int = 1
var next_warrant_seq: int = 1
var _notice_seq: int = 1

# Live runtime config knobs (100% backward compatible at defaults!)
var knob_guild_politics: float = 1.0
var knob_ley_density: float = 1.0
var knob_prevalence: String = "common"
var knob_prevalence_mult: float = 1.0
var knob_learning_speed: float = 1.0
var knob_lore_density: float = 1.0

# Optional non-owning live cross-subsystem bridges (re-attachable, not serialized)
var notice_feed: NoticeFeed = null
var astronomy_sim: AstronomyOmensSim = null
var weather_sim: WeatherClimateSim = null
var item_ledger: ItemLedger = null
var religion_sim: ReligionMythsSim = null
var library_sim: LibraryPressSim = null
var matter_arena: M9SpellComposer.MatterArena = null


func _init(p_world_seed: int = 7171717171717171, p_tick: int = 1440 * 14, p_year: int = 104) -> void:
	world_seed = p_world_seed
	current_tick = maxi(0, p_tick)
	current_year = maxi(1, p_year)
	ensure_commands_registered()
	_seed_fallback_world()


func apply_knobs(overrides: Dictionary) -> void:
	if overrides.is_empty():
		return
	var ley_changed := false
	if overrides.has("magic.guild_politics"):
		var raw_gp: Variant = overrides["magic.guild_politics"]
		if (raw_gp is float or raw_gp is int) and not (raw_gp is bool) and is_finite(float(raw_gp)):
			knob_guild_politics = clampf(float(raw_gp), 0.0, 3.0)
	if overrides.has("magic.ley_density"):
		var raw_ld: Variant = overrides["magic.ley_density"]
		if (raw_ld is float or raw_ld is int) and not (raw_ld is bool) and is_finite(float(raw_ld)):
			knob_ley_density = clampf(float(raw_ld), 0.0, 3.0)
			ley_changed = true
	if overrides.has("magic.prevalence"):
		var raw_p := String(overrides["magic.prevalence"]).strip_edges().to_lower()
		if PREVALENCE_SCALE.has(raw_p):
			knob_prevalence = raw_p
			knob_prevalence_mult = float(PREVALENCE_SCALE[raw_p])
			ley_changed = true
	if overrides.has("magic.learning_speed"):
		var raw_ls: Variant = overrides["magic.learning_speed"]
		if (raw_ls is float or raw_ls is int) and not (raw_ls is bool) and is_finite(float(raw_ls)):
			knob_learning_speed = clampf(float(raw_ls), 0.25, 4.0)
	if overrides.has("magic.lore_density"):
		var raw_lo: Variant = overrides["magic.lore_density"]
		if (raw_lo is float or raw_lo is int) and not (raw_lo is bool) and is_finite(float(raw_lo)):
			knob_lore_density = clampf(float(raw_lo), 0.0, 3.0)
	if ley_changed:
		_apply_ley_density_to_nodes()


func _effective_ley_scale() -> float:
	return clampf(knob_ley_density * knob_prevalence_mult, 0.0, 6.0)


func _apply_ley_density_to_nodes() -> void:
	var eff_scale := _effective_ley_scale()
	for nid: int in _sorted_int_keys(ley_nodes):
		var ln: Dictionary = ley_nodes[nid]
		var base_flux := int(ln.get("base_flux_bps", 6500))
		if eff_scale <= 0.0:
			ln["ley_flux_bps"] = 0
			ln["max_flux_bps"] = 0
			ln["recharge_per_day_bps"] = 0
			ln["dead_zone"] = true
		elif is_equal_approx(eff_scale, 1.0):
			ln["max_flux_bps"] = LEY_MAX_FLUX_BPS
			ln["ley_flux_bps"] = clampi(base_flux, 0, LEY_MAX_FLUX_BPS)
			ln["recharge_per_day_bps"] = LEY_NATURAL_RECHARGE_PER_DAY_BPS
			ln["dead_zone"] = int(ln["ley_flux_bps"]) < LEY_DEAD_ZONE_THRESHOLD_BPS
		else:
			var scaled_max := clampi(int(round(float(LEY_MAX_FLUX_BPS) * eff_scale)), 1000, LEY_MAX_FLUX_BPS * 6)
			var scaled_flux := clampi(int(round(float(base_flux) * eff_scale)), 0, scaled_max)
			ln["max_flux_bps"] = scaled_max
			ln["ley_flux_bps"] = scaled_flux
			ln["recharge_per_day_bps"] = maxi(1, int(round(float(LEY_NATURAL_RECHARGE_PER_DAY_BPS) * eff_scale)))
			ln["dead_zone"] = scaled_flux < LEY_DEAD_ZONE_THRESHOLD_BPS


func effective_ley_node_count() -> int:
	var eff_scale := _effective_ley_scale()
	if eff_scale <= 0.0 or ley_nodes.is_empty():
		return 0
	if is_equal_approx(eff_scale, 1.0):
		return ley_nodes.size()
	return maxi(1, int(round(float(ley_nodes.size()) * eff_scale)))


func total_active_ley_flux_bps() -> int:
	var total := 0
	for nid: int in _sorted_int_keys(ley_nodes):
		var ln: Dictionary = ley_nodes[nid]
		if not bool(ln.get("dead_zone", false)):
			total += maxi(0, int(ln.get("ley_flux_bps", 0)))
	return total


func effective_archive_lore_count(base_tomes: int = 12) -> int:
	if base_tomes <= 0 or knob_lore_density <= 0.0:
		return 0
	if is_equal_approx(knob_lore_density, 1.0):
		return base_tomes
	return maxi(1, int(round(float(base_tomes) * knob_lore_density)))


func evaluate_guild_politics_pressure(college_key: String = "") -> Dictionary:
	var clean_key := college_key.strip_edges().to_lower()
	var sanctioned := true
	if clean_key != "" and colleges.has(clean_key):
		sanctioned = bool((colleges[clean_key] as Dictionary).get("orthodox_sanctioned", true))
	var base_schism := 1800 if sanctioned else 2600
	var base_licensing := 1200 if sanctioned else 2000
	var warrant_pressure := mini(2000, heresy_warrants.size() * 400)
	var schism_bps := 0
	var licensing_bps := 0
	if knob_guild_politics > 0.0:
		schism_bps = clampi(int(round(float(base_schism + warrant_pressure) * knob_guild_politics)), 0, BPS_SCALE)
		licensing_bps = clampi(int(round(float(base_licensing) * knob_guild_politics)), 0, BPS_SCALE)
	return {
		"college_key": clean_key,
		"orthodox_sanctioned": sanctioned,
		"guild_politics_scale": snappedf(knob_guild_politics, 0.001),
		"schism_pressure_bps": schism_bps,
		"licensing_raid_rate_bps": licensing_bps,
		"escalation_active": knob_guild_politics > 0.0,
	}


static func ensure_commands_registered() -> bool:
	var all_ok := true
	for row: Array in ACADEMY_COMMANDS:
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
	var salt := RealmRng.draw_u64(world_seed, (slot + 1) * 197 + seq, RealmRng.STREAM_SYS_ID_SALT, seq, (tag >> 56) & 0xFF) & 0x0000FFFFFFFFFFFF
	return tag | (salt & 0x00FFFFFFFFFFFFFF)


func _seed_fallback_world() -> void:
	settlements.clear()
	realms.clear()
	colleges.clear()
	ley_nodes.clear()
	for r: Dictionary in FALLBACK_REALMS:
		realms[int(r["id"])] = r.duplicate(true)
	for s: Dictionary in FALLBACK_SETTLEMENTS:
		var sid := int(s["id"])
		settlements[sid] = _make_settlement_record(
			sid,
			String(s["name"]),
			int(s["owner"]),
			int(s["population"]),
			bool(s["coastal"]),
			String(s["biome"])
		)
	_anchor_colleges_and_ley_nodes()


func _make_settlement_record(sid: int, sname: String, owner_rid: int, pop: int, is_coastal: bool, biome: String) -> Dictionary:
	return {
		"id": sid,
		"name": sname,
		"owner": owner_rid,
		"population": maxi(120, pop),
		"coastal": is_coastal,
		"biome": biome,
		"siege_hazard_bps": 6200,
		"raid_hazard_bps": 5800,
		"blight_hazard_bps": 5400,
		"active_ward_bps": 0,
		"wardstone_ids": [],
		"orthodox_watch": false,
		"orthodox_faith_id": 0,
		"orthodox_faith_name": "",
		"drought_relief_count": 0,
		"flood_warning_count": 0,
	}


# ==============================================================================
# Live Cross-Subsystem Attachment & Chronicle Synchronization
# ==============================================================================

func attach_notice_feed(feed: NoticeFeed) -> void:
	notice_feed = feed
	if notice_feed != null:
		for sl: int in active_slots():
			notice_feed.register_slot(sl)


func attach_astronomy_sim(astro: AstronomyOmensSim) -> void:
	astronomy_sim = astro
	if astronomy_sim != null:
		current_tick = maxi(current_tick, astronomy_sim.current_tick)


func attach_weather_sim(wsim: WeatherClimateSim) -> void:
	weather_sim = wsim


func attach_item_ledger(ledger: ItemLedger) -> void:
	item_ledger = ledger


func attach_religion_sim(rel: ReligionMythsSim) -> void:
	religion_sim = rel
	_sync_orthodox_provinces()


func attach_library_sim(lib: LibraryPressSim) -> void:
	library_sim = lib


func attach_matter_arena(arena: M9SpellComposer.MatterArena) -> void:
	matter_arena = arena


## Synchronizes Collegium seats, ancient stone Ley-Nodes & orthodox temple provinces from live C++ Chronicle!
func sync_from_chronicle(chronicle: Object, rel_sim: ReligionMythsSim = null) -> Dictionary:
	if rel_sim != null:
		religion_sim = rel_sim
	if chronicle == null or not chronicle.has_method(&"get_settlements"):
		_sync_orthodox_provinces()
		return {"ok": false, "error": "invalid_chronicle", "chronicle_bound": false}

	var raw_setls: Variant = chronicle.call(&"get_settlements")
	if not (raw_setls is Array) or (raw_setls as Array).is_empty():
		_sync_orthodox_provinces()
		return {"ok": false, "error": "empty_chronicle_settlements", "chronicle_bound": false}

	chronicle_bound = true
	if chronicle.has_method(&"get_year"):
		current_year = maxi(1, int(chronicle.call(&"get_year")))
	if chronicle.has_method(&"get_tick"):
		current_tick = maxi(current_tick, int(chronicle.call(&"get_tick")))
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

	var prev_setls := settlements.duplicate(true)
	settlements.clear()
	var biomes_cycle := ["temperate_meadow", "karst", "coastal_cliffs", "highland_moor"]
	var idx := 0
	for sv in (raw_setls as Array):
		if not (sv is Dictionary):
			continue
		var sd: Dictionary = sv
		var sid := int(sd.get("id", 0))
		var sname := String(sd.get("name", "Settlement %d" % sid))
		var owner_id := int(sd.get("owner", 0))
		var pop := maxi(150, int(sd.get("pop", sd.get("population", 650))))
		var coastal := bool(sd.get("coastal", (idx % 3 == 2)))
		var biome := String(sd.get("biome", biomes_cycle[idx % biomes_cycle.size()]))
		var rec := _make_settlement_record(sid, sname, owner_id, pop, coastal, biome)
		if prev_setls.has(sid):
			var prev: Dictionary = prev_setls[sid]
			rec["siege_hazard_bps"] = int(prev.get("siege_hazard_bps", rec["siege_hazard_bps"]))
			rec["raid_hazard_bps"] = int(prev.get("raid_hazard_bps", rec["raid_hazard_bps"]))
			rec["blight_hazard_bps"] = int(prev.get("blight_hazard_bps", rec["blight_hazard_bps"]))
			rec["active_ward_bps"] = int(prev.get("active_ward_bps", 0))
			rec["wardstone_ids"] = (prev.get("wardstone_ids", []) as Array).duplicate()
		settlements[sid] = rec
		idx += 1

	_anchor_colleges_and_ley_nodes()
	_sync_orthodox_provinces()

	return {
		"ok": true,
		"chronicle_bound": true,
		"settlement_count": settlements.size(),
		"realm_count": realms.size(),
		"college_count": colleges.size(),
		"ley_node_count": ley_nodes.size(),
		"orthodox_province_count": _count_orthodox_provinces(),
		"year": current_year,
		"tick": current_tick,
	}


func _anchor_colleges_and_ley_nodes() -> void:
	var sids := _sorted_int_keys(settlements)
	if sids.is_empty():
		return
	colleges.clear()
	ley_nodes.clear()
	next_ley_seq = 1

	# Anchor all 4 sanctioned Arcane Colleges to distinct Chronicle seats
	for i in COLLEGE_ORDER.size():
		var ckey: String = COLLEGE_ORDER[i]
		var spec: Dictionary = COLLEGE_CATALOG[ckey]
		var seat_sid: int = sids[i % sids.size()]
		var srow: Dictionary = settlements[seat_sid]
		var col_id := _alloc_id64(COLLEGE_ID_TAG, i, i + 1)
		var arms := HeraldryGenerator.generate_arms(world_seed, col_id & 0x7FFFFFFF, "imperial", {
			"entity_kind": "collegium",
			"entity_name": String(spec["name"]),
			"division": String(spec["division"]),
			"field_primary": String(spec["field_primary"]),
			"field_secondary": String(spec["field_secondary"]),
			"charge": String(spec["charge"]),
			"charge_tincture": String(spec["charge_tincture"]),
		})
		colleges[ckey] = {
			"college_id": col_id,
			"key": ckey,
			"name": String(spec["name"]),
			"specialty": String(spec["specialty"]),
			"motto": String(spec["motto"]),
			"diorama_id": String(spec["diorama_id"]),
			"seat_settlement_id": seat_sid,
			"seat_settlement_name": String(srow["name"]),
			"realm_id": int(srow["owner"]),
			"orthodox_sanctioned": bool(spec["orthodox_sanctioned"]),
			"heraldry_blazon": String(arms.get("blazon", "")),
			"member_slots": [],
			"thesis_count": 0,
		}

	# Seed regional Ancient Stone Ley-Nodes anchored to Chronicle seats (up to 6 nodes)
	var node_count := mini(sids.size(), 6)
	var node_names := [
		"Standing Stones of %s",
		"Sunken Obelisk of %s",
		"Barrow Ley-Nexus of %s",
		"High Cairn of %s",
		"Basalt Ring of %s",
		"Tide-Carved Menhir of %s",
	]
	for ni in node_count:
		var sid: int = sids[ni]
		var srow: Dictionary = settlements[sid]
		var nid := _alloc_id64(LEY_NODE_ID_TAG, ni, next_ley_seq)
		next_ley_seq += 1
		# Base ley-flux strictly deterministic via RealmRng.STREAM_WG_LEY (5800..8200 bp)
		var base_flux := RealmRng.draw_int_range(world_seed, sid, RealmRng.STREAM_WG_LEY, ni + 1, 0, 5800, 8200)
		var college_key: String = COLLEGE_ORDER[ni % COLLEGE_ORDER.size()]
		ley_nodes[nid] = {
			"ley_node_id": nid,
			"name": node_names[ni % node_names.size()] % String(srow["name"]),
			"settlement_id": sid,
			"settlement_name": String(srow["name"]),
			"college_key": college_key,
			"biome": String(srow["biome"]),
			"coastal": bool(srow["coastal"]),
			"base_flux_bps": base_flux,
			"ley_flux_bps": base_flux,
			"max_flux_bps": LEY_MAX_FLUX_BPS,
			"recharge_per_day_bps": LEY_NATURAL_RECHARGE_PER_DAY_BPS,
			"dead_zone": false,
			"orthodox_watch": (ni != 3),  # Cloister node (index 3) is veiled; others watched by orthodoxy
			"orthodox_faith_id": 0,
			"orthodox_faith_name": "Solar Canon of Orthodoxy",
			"rituals_channeled": 0,
		}
	if not is_equal_approx(knob_ley_density, 1.0) or not is_equal_approx(knob_prevalence_mult, 1.0):
		_apply_ley_density_to_nodes()


func _sync_orthodox_provinces() -> void:
	if religion_sim == null or religion_sim.faiths.is_empty():
		# Even without religion_sim attached, mark default orthodox watch provinces
		var sids := _sorted_int_keys(settlements)
		for i in sids.size():
			var srow: Dictionary = settlements[sids[i]]
			srow["orthodox_watch"] = (i != 3)
			srow["orthodox_faith_name"] = "Solar Canon of Orthodoxy"
		return

	var faith_ids := _sorted_int_keys(religion_sim.faiths)
	var default_fid: int = faith_ids[0]
	var default_fname := String((religion_sim.faiths[default_fid] as Dictionary).get("name", "Solar Canon"))

	# Map adherent settlements to their orthodox faith
	var setl_to_faith := {}
	for fid: int in faith_ids:
		var f: Dictionary = religion_sim.faiths[fid]
		for sv in (f.get("adherent_settlements", []) as Array):
			var sid := int(sv)
			if not setl_to_faith.has(sid):
				setl_to_faith[sid] = {"faith_id": fid, "faith_name": String(f["name"]), "zeal": int((f["doctrines"] as Dictionary).get("zeal", 20))}

	for sid: int in _sorted_int_keys(settlements):
		var srow: Dictionary = settlements[sid]
		if setl_to_faith.has(sid):
			var fm: Dictionary = setl_to_faith[sid]
			srow["orthodox_watch"] = true
			srow["orthodox_faith_id"] = int(fm["faith_id"])
			srow["orthodox_faith_name"] = String(fm["faith_name"])
		else:
			srow["orthodox_watch"] = true
			srow["orthodox_faith_id"] = default_fid
			srow["orthodox_faith_name"] = default_fname

	for nid: int in _sorted_int_keys(ley_nodes):
		var ln: Dictionary = ley_nodes[nid]
		var sid := int(ln["settlement_id"])
		var srow: Dictionary = settlements.get(sid, {})
		var is_cloister := String(ln["college_key"]) == "sunken_cloister_salt"
		ln["orthodox_watch"] = (not is_cloister) and bool(srow.get("orthodox_watch", true))
		ln["orthodox_faith_id"] = int(srow.get("orthodox_faith_id", default_fid))
		ln["orthodox_faith_name"] = String(srow.get("orthodox_faith_name", default_fname))


func _count_orthodox_provinces() -> int:
	var c := 0
	for sid: int in _sorted_int_keys(settlements):
		if bool((settlements[sid] as Dictionary).get("orthodox_watch", false)):
			c += 1
	return c


# ==============================================================================
# Slot Lifecycle (Strict Multiplayer Isolation: slot 0 vs slot 1)
# ==============================================================================

func register_slot(
	slot: int,
	display_name: String = "",
	college_key: String = "",
	start_coin_cp: int = 2400,
	person_id: int = 0
) -> Dictionary:
	if not is_valid_slot(slot):
		return {"ok": false, "error": "invalid_slot"}
	if slots.has(slot):
		return {"ok": true, "slot": slot, "already_registered": true}
	var clean_name := display_name.strip_edges()
	if clean_name == "":
		clean_name = "Mage_%d" % slot
	var pid := person_id if person_id > 0 else (90000 + slot + 1)
	var clean_col := college_key.strip_edges().to_lower()
	if clean_col != "" and not colleges.has(clean_col):
		clean_col = ""
	var sids := _sorted_int_keys(settlements)
	var home_sid := sids[0] if not sids.is_empty() else 2001
	if clean_col != "" and colleges.has(clean_col):
		home_sid = int((colleges[clean_col] as Dictionary)["seat_settlement_id"])
		var mslots: Array = (colleges[clean_col] as Dictionary)["member_slots"]
		if not (slot in mslots):
			mslots.append(slot)

	slots[slot] = {
		"slot": slot,
		"person_id": pid,
		"display_name": clean_name,
		"college_key": clean_col,
		"home_settlement_id": home_sid,
		"rank_index": RANK_INITIATE,
		"rank_name": RANK_NAMES[RANK_INITIATE],
		"mastery_points": 0,
		"theses_defended": [],           # Array[Dictionary]
		"coin_cp": maxi(0, start_coin_cp),
		"royal_patronage_bps": 0,
		"patronage_earned_cp": 0,
		"wardstones_inscribed": [],      # Array[int wardstone_id]
		"grimoires_bound": [],           # Array[int grimoire_id]
		"rituals_completed": 0,
		"tempests_called": 0,
		"backlash_count": 0,
		"mana_burn_severity_bps": 0,
		"active_injuries": [],           # Array[String] e.g. ["ley_backlash"]
		"heresy_branded": false,
		"heresy_infamy_bps": 0,
		"heresy_warrants_count": 0,
		"warrant_ids": [],               # Array[int warrant_id]
		"command_seq": 0,
	}
	if notice_feed != null:
		notice_feed.register_slot(slot)
	return {"ok": true, "slot": slot}


func unregister_slot(slot: int) -> void:
	slots.erase(slot)


func has_slot(slot: int) -> bool:
	return slots.has(slot)


func active_slots() -> Array[int]:
	return _sorted_int_keys(slots)


func get_slot_state(slot: int) -> Dictionary:
	if not slots.has(slot):
		return {}
	return (slots[slot] as Dictionary).duplicate(true)


func slot_hash(slot: int) -> String:
	if not slots.has(slot):
		return ""
	return RealmRng.hash_variant(slots[slot])


# ==============================================================================
# Celestial Conjunction Physics & Ley-Line Recharge
# ==============================================================================

## Evaluates live celestial conjunction ley-resonance potency (+bp) and unshielded backlash risk (+bp)
## directly from attached `AstronomyOmensSim` (or deterministic 28-day fallback).
func compute_celestial_resonance() -> Dictionary:
	var lunar_day := posmod(current_tick / TICKS_PER_DAY, 28)
	var lunar_phase := AstronomyOmensSim.phase_name_for_lunar_day(lunar_day)
	var illum_bp := AstronomyOmensSim.illumination_bps_for_day(current_tick / TICKS_PER_DAY)
	var is_blood_moon := false
	var is_solar_eclipse := false
	var is_comet := false
	var comet_name := ""
	var astro_tick := current_tick

	if astronomy_sim != null:
		var eph := astronomy_sim.get_current_ephemeris()
		astro_tick = int(eph.get("tick", current_tick))
		lunar_day = int(eph.get("lunar_day", lunar_day))
		lunar_phase = String(eph.get("lunar_phase", lunar_phase))
		illum_bp = int(eph.get("lunar_illumination_bps", illum_bp))
		var ev: Dictionary = eph.get("events", {})
		is_blood_moon = bool(ev.get("is_blood_moon", false))
		is_solar_eclipse = bool(ev.get("is_solar_eclipse", false))
		is_comet = bool(ev.get("is_comet_passage", false))
		comet_name = String(ev.get("comet_name", ""))

	var potency_bonus_bps := 0
	var backlash_risk_bonus_bps := 200
	var conjunction_kind := "ordinary_tide"
	var conjunction_label := "Ordinary Lunar Tide"

	if is_blood_moon:
		potency_bonus_bps = CONJUNCTION_BLOOD_MOON_POTENCY_BPS
		backlash_risk_bonus_bps = CONJUNCTION_BLOOD_MOON_BACKLASH_BPS
		conjunction_kind = "blood_moon"
		conjunction_label = "Blood Moon Eclipse (+40%)"
	elif is_solar_eclipse:
		potency_bonus_bps = CONJUNCTION_SOLAR_ECLIPSE_POTENCY_BPS
		backlash_risk_bonus_bps = CONJUNCTION_SOLAR_ECLIPSE_BACKLASH_BPS
		conjunction_kind = "solar_eclipse"
		conjunction_label = "Solar Eclipse Syzygy (+32%)"
	elif lunar_phase == "full_moon":
		potency_bonus_bps = CONJUNCTION_FULL_MOON_POTENCY_BPS
		backlash_risk_bonus_bps = CONJUNCTION_FULL_MOON_BACKLASH_BPS
		conjunction_kind = "full_moon"
		conjunction_label = "Full Moon Convergence (+20%)"
	else:
		potency_bonus_bps = (illum_bp * 800) / BPS_SCALE
		backlash_risk_bonus_bps = 200 + (illum_bp * 400) / BPS_SCALE

	if is_comet:
		potency_bonus_bps += CONJUNCTION_COMET_POTENCY_BPS
		backlash_risk_bonus_bps += CONJUNCTION_COMET_BACKLASH_BPS
		conjunction_label += " + Comet"

	return {
		"tick": astro_tick,
		"lunar_day": lunar_day,
		"lunar_phase": lunar_phase,
		"lunar_illumination_bps": illum_bp,
		"is_blood_moon": is_blood_moon,
		"is_solar_eclipse": is_solar_eclipse,
		"is_comet_passage": is_comet,
		"comet_name": comet_name,
		"conjunction_kind": conjunction_kind,
		"conjunction_label": conjunction_label,
		"potency_bonus_bps": potency_bonus_bps,
		"total_potency_bps": BPS_SCALE + potency_bonus_bps,
		"backlash_risk_bonus_bps": backlash_risk_bonus_bps,
	}


## Advances multi-day world time & naturally recharges depleted Ley-Nodes out of Arcane Dead-Zones!
func advance_days(days: int, sync_astronomy: bool = false) -> Dictionary:
	if days <= 0:
		return {"ok": false, "error": "days_must_be_positive"}
	current_tick += days * TICKS_PER_DAY
	if sync_astronomy and astronomy_sim != null:
		astronomy_sim.advance_ticks(days * TICKS_PER_DAY)

	var cel := compute_celestial_resonance()
	# Celestial conjunction accelerates natural ley recharge modestly
	var bonus_per_day := (int(cel["potency_bonus_bps"]) * 12) / 100
	var recovered_nodes: Array[int] = []
	for nid: int in _sorted_int_keys(ley_nodes):
		var ln: Dictionary = ley_nodes[nid]
		var was_dead := bool(ln["dead_zone"])
		var gain := (int(ln["recharge_per_day_bps"]) + bonus_per_day) * days
		var new_flux := clampi(int(ln["ley_flux_bps"]) + gain, 0, int(ln["max_flux_bps"]))
		ln["ley_flux_bps"] = new_flux
		if was_dead and new_flux >= LEY_RECOVERY_THRESHOLD_BPS:
			ln["dead_zone"] = false
			recovered_nodes.append(nid)
	return {
		"ok": true,
		"days_advanced": days,
		"current_tick": current_tick,
		"recovered_ley_node_ids": recovered_nodes,
		"celestial": cel,
	}


func _drain_ley_node(ln: Dictionary, drain_bps: int) -> Dictionary:
	var before := int(ln["ley_flux_bps"])
	var after := maxi(0, before - drain_bps)
	ln["ley_flux_bps"] = after
	ln["rituals_channeled"] = int(ln["rituals_channeled"]) + 1
	var entered_dead_zone := false
	if after < LEY_DEAD_ZONE_THRESHOLD_BPS:
		if not bool(ln["dead_zone"]):
			entered_dead_zone = true
		ln["dead_zone"] = true
	return {
		"flux_before_bps": before,
		"flux_after_bps": after,
		"drain_bps": drain_bps,
		"dead_zone": bool(ln["dead_zone"]),
		"entered_dead_zone": entered_dead_zone,
	}


func _check_ley_node_available(ley_node_id: int) -> Dictionary:
	if not ley_nodes.has(ley_node_id):
		return {"ok": false, "error": "unknown_ley_node_id"}
	var ln: Dictionary = ley_nodes[ley_node_id]
	if bool(ln["dead_zone"]) or int(ln["ley_flux_bps"]) < LEY_DEAD_ZONE_THRESHOLD_BPS:
		return {
			"ok": false,
			"error": "ley_exhausted",
			"ley_node_id": ley_node_id,
			"ley_flux_bps": int(ln["ley_flux_bps"]),
			"dead_zone": true,
		}
	return {"ok": true, "node": ln}


# ==============================================================================
# Command 1: `academy_defend_thesis` — Collegium Enrollment & 4-Rank Ladder
# ==============================================================================

func defend_thesis(slot: int, college_id: String, thesis_title: String) -> Dictionary:
	if not has_slot(slot):
		return {"ok": false, "error": "unregistered_slot"}
	var ckey := college_id.strip_edges().to_lower()
	if not colleges.has(ckey):
		return {"ok": false, "error": "unknown_college_id"}
	var clean_title := thesis_title.strip_edges()
	if clean_title == "":
		return {"ok": false, "error": "empty_thesis_title"}

	current_tick += 1
	var sl: Dictionary = slots[slot]
	var col: Dictionary = colleges[ckey]
	sl["college_key"] = ckey
	sl["home_settlement_id"] = int(col["seat_settlement_id"])
	var mslots: Array = col["member_slots"]
	if not (slot in mslots):
		mslots.append(slot)
		mslots.sort()

	var cur_rank := int(sl["rank_index"])
	var prev_rank_name := String(sl["rank_name"])
	var base_mastery_gain := 140 if cur_rank == RANK_INITIATE else (180 if cur_rank == RANK_ACOLYTE else 260)
	var mastery_gain := base_mastery_gain
	if not is_equal_approx(knob_learning_speed, 1.0) or not is_equal_approx(knob_lore_density, 1.0):
		var lore_mult := 0.5 + 0.5 * knob_lore_density
		mastery_gain = maxi(1, int(round(float(base_mastery_gain) * knob_learning_speed * lore_mult)))
	sl["mastery_points"] = int(sl["mastery_points"]) + mastery_gain

	var promoted := false
	if cur_rank < RANK_ARCHMAGE:
		var next_r := cur_rank + 1
		if int(sl["mastery_points"]) >= int(RANK_MASTERY_REQ[next_r]):
			sl["rank_index"] = next_r
			sl["rank_name"] = RANK_NAMES[next_r]
			promoted = true

	var new_rank := int(sl["rank_index"])
	var stipend_cp := int(RANK_STIPEND_CP[new_rank])
	sl["coin_cp"] = int(sl["coin_cp"]) + stipend_cp
	if bool(col["orthodox_sanctioned"]):
		var pat_delta := 450 if is_equal_approx(knob_guild_politics, 1.0) else int(round(450.0 * knob_guild_politics))
		sl["royal_patronage_bps"] = clampi(int(sl["royal_patronage_bps"]) + pat_delta, 0, BPS_SCALE)
		sl["patronage_earned_cp"] = int(sl["patronage_earned_cp"]) + stipend_cp

	var thesis_rec := {
		"tick": current_tick,
		"college_key": ckey,
		"college_name": String(col["name"]),
		"title": clean_title,
		"rank_achieved": String(sl["rank_name"]),
		"mastery_gain": mastery_gain,
		"stipend_cp": stipend_cp,
	}
	(sl["theses_defended"] as Array).append(thesis_rec)
	col["thesis_count"] = int(col["thesis_count"]) + 1
	sl["command_seq"] = int(sl["command_seq"]) + 1

	_emit_notice_event(slot, "event.SpellDiscovered", int(col["seat_settlement_id"]),
		"%s defended '%s' before %s -> rank %s (+%d cp stipend)." % [
			String(sl["display_name"]), clean_title, String(col["name"]), String(sl["rank_name"]), stipend_cp
		], true)

	command_history.append({
		"op": "academy_defend_thesis",
		"slot": slot,
		"college_id": ckey,
		"thesis_title": clean_title,
		"new_rank": String(sl["rank_name"]),
		"tick": current_tick,
	})
	return {
		"ok": true,
		"slot": slot,
		"college_key": ckey,
		"college_name": String(col["name"]),
		"prev_rank": prev_rank_name,
		"new_rank": String(sl["rank_name"]),
		"rank_index": new_rank,
		"promoted": promoted,
		"mastery_points": int(sl["mastery_points"]),
		"stipend_cp": stipend_cp,
	}


# ==============================================================================
# Command 2: `academy_cast_city_ward` (CAST_CITY_WARD) — Runic Wardstone & Royal Patronage
# ==============================================================================

func cast_city_ward(slot: int, settlement_id: int, ley_node_id: int) -> Dictionary:
	if not has_slot(slot):
		return {"ok": false, "error": "unregistered_slot"}
	if not settlements.has(settlement_id):
		return {"ok": false, "error": "unknown_settlement_id"}
	var sl: Dictionary = slots[slot]
	if int(sl["rank_index"]) < RANK_MAGISTER:
		return {
			"ok": false,
			"error": "rank_too_low",
			"required_rank": RANK_NAMES[RANK_MAGISTER],
			"actual_rank": String(sl["rank_name"]),
		}
	var lcheck := _check_ley_node_available(ley_node_id)
	if not bool(lcheck["ok"]):
		return lcheck
	var ln: Dictionary = lcheck["node"]

	current_tick += 1
	var cel := compute_celestial_resonance()
	var drain := _drain_ley_node(ln, WARD_LEY_DRAIN_BPS)

	# Compute pure integer ward potency & siege/raid/blight hazard cut (3800..7500 bp)
	var rank_bonus_bps := int(sl["rank_index"]) * 350
	var ward_strength_bps := clampi(3800 + rank_bonus_bps + (int(cel["potency_bonus_bps"]) * 65) / 100, 3500, 7500)
	var setl: Dictionary = settlements[settlement_id]
	var siege_before := int(setl["siege_hazard_bps"])
	var raid_before := int(setl["raid_hazard_bps"])
	var blight_before := int(setl["blight_hazard_bps"])
	setl["siege_hazard_bps"] = maxi(400, siege_before - (siege_before * ward_strength_bps) / BPS_SCALE)
	setl["raid_hazard_bps"] = maxi(400, raid_before - (raid_before * ward_strength_bps) / BPS_SCALE)
	setl["blight_hazard_bps"] = maxi(300, blight_before - (blight_before * ward_strength_bps) / BPS_SCALE)
	setl["active_ward_bps"] = maxi(int(setl["active_ward_bps"]), ward_strength_bps)

	var wid := _alloc_id64(WARD_ID_TAG, slot, next_ward_seq)
	next_ward_seq += 1
	var wname := "Runic Wardstone of %s" % String(setl["name"])
	var ledger_item_id := _mint_arcane_item_into_ledger(
		slot,
		"arcane_runic_wardstone",
		wname,
		wid,
		{
			"kind": "runic_wardstone",
			"settlement_id": settlement_id,
			"settlement_name": String(setl["name"]),
			"ward_strength_bps": ward_strength_bps,
			"charges_remaining": WARDSTONE_MAX_CHARGES,
			"max_charges": WARDSTONE_MAX_CHARGES,
			"conjunction": String(cel["conjunction_kind"]),
			"value_cp": 2400 + ward_strength_bps / 4,
		},
		String(setl["name"]),
		"collegium_runic_wardstone"
	)

	var wrec := {
		"wardstone_id": wid,
		"ledger_item_id": ledger_item_id,
		"name": wname,
		"creator_slot": slot,
		"creator_name": String(sl["display_name"]),
		"settlement_id": settlement_id,
		"settlement_name": String(setl["name"]),
		"ley_node_id": ley_node_id,
		"ward_strength_bps": ward_strength_bps,
		"max_charges": WARDSTONE_MAX_CHARGES,
		"charges_remaining": WARDSTONE_MAX_CHARGES,
		"depleted": false,
		"conjunction_kind": String(cel["conjunction_kind"]),
		"inscribed_tick": current_tick,
	}
	wardstones[wid] = wrec
	(setl["wardstone_ids"] as Array).append(wid)
	(sl["wardstones_inscribed"] as Array).append(wid)
	sl["rituals_completed"] = int(sl["rituals_completed"]) + 1
	var ward_mastery := 65 if is_equal_approx(knob_learning_speed, 1.0) else maxi(1, int(round(65.0 * knob_learning_speed)))
	sl["mastery_points"] = int(sl["mastery_points"]) + ward_mastery
	# Collegiate Ward-Weaving earns Royal Patronage & crown stipend!
	var patronage_cp := 550
	sl["royal_patronage_bps"] = clampi(int(sl["royal_patronage_bps"]) + 1250, 0, BPS_SCALE)
	sl["patronage_earned_cp"] = int(sl["patronage_earned_cp"]) + patronage_cp
	sl["coin_cp"] = int(sl["coin_cp"]) + patronage_cp
	sl["command_seq"] = int(sl["command_seq"]) + 1

	var r_id := _record_ritual("CAST_CITY_WARD", slot, ley_node_id, settlement_id, cel, drain, {
		"wardstone_id": wid,
		"ledger_item_id": ledger_item_id,
		"ward_strength_bps": ward_strength_bps,
		"patronage_cp": patronage_cp,
	})

	var notice_txt := "ROYAL PATRONAGE: %s inscribed %s (-%d%% siege/raid/blight hazard, +%d cp crown grant)." % [
		String(sl["display_name"]), wname, ward_strength_bps / 100, patronage_cp
	]
	_emit_notice_event(slot, "event.LicenceIssued", settlement_id, notice_txt, true)
	_emit_notice_deed(slot, "Consecrate", settlement_id, notice_txt)

	command_history.append({
		"op": "academy_cast_city_ward",
		"slot": slot,
		"settlement_id": settlement_id,
		"ley_node_id": ley_node_id,
		"wardstone_id": wid,
		"tick": current_tick,
	})
	return {
		"ok": true,
		"ritual_id": r_id,
		"wardstone_id": wid,
		"ledger_item_id": ledger_item_id,
		"ward_strength_bps": ward_strength_bps,
		"siege_hazard_before_bps": siege_before,
		"siege_hazard_after_bps": int(setl["siege_hazard_bps"]),
		"raid_hazard_after_bps": int(setl["raid_hazard_bps"]),
		"blight_hazard_after_bps": int(setl["blight_hazard_bps"]),
		"royal_patronage_bps": int(sl["royal_patronage_bps"]),
		"patronage_cp": patronage_cp,
		"ley_drain": drain,
		"celestial": cel,
		"wardstone": wrec.duplicate(true),
	}


## Consumes 1 real charge from an inscribed Runic Wardstone to repel a siege/raid/blight hazard!
func consume_wardstone_charge(slot: int, wardstone_id: int, threat_kind: String = "raid") -> Dictionary:
	if not has_slot(slot):
		return {"ok": false, "error": "unregistered_slot"}
	if not wardstones.has(wardstone_id):
		return {"ok": false, "error": "unknown_wardstone_id"}
	var w: Dictionary = wardstones[wardstone_id]
	if bool(w["depleted"]) or int(w["charges_remaining"]) <= 0:
		return {"ok": false, "error": "wardstone_depleted", "wardstone_id": wardstone_id}

	current_tick += 1
	var rem := int(w["charges_remaining"]) - 1
	w["charges_remaining"] = rem
	w["depleted"] = (rem <= 0)

	var setl: Dictionary = settlements.get(int(w["settlement_id"]), {})
	if w["depleted"] and not setl.is_empty():
		setl["active_ward_bps"] = 0

	var ledger_iid := int(w.get("ledger_item_id", 0))
	if item_ledger != null and ledger_iid > 0 and item_ledger.is_slot_active(slot):
		var item: ItemModel = item_ledger.get_item(slot, ledger_iid)
		if item != null:
			var sl: Dictionary = slots[slot]
			item.record_event(
				"ward_discharged",
				maxi(current_tick, item_ledger.current_tick),
				current_year,
				int(sl["person_id"]),
				String(sl["display_name"]),
				String(w["settlement_name"]),
				"Repelled %s threat (%d/%d charges left)" % [threat_kind, rem, int(w["max_charges"])]
			)
	return {
		"ok": true,
		"wardstone_id": wardstone_id,
		"threat_repelled": threat_kind,
		"charges_remaining": rem,
		"depleted": bool(w["depleted"]),
	}


# ==============================================================================
# Command 3: `academy_cast_tempest_rain` (CAST_TEMPEST_RAIN) — WeatherClimateSim Shift
# ==============================================================================

func cast_tempest_rain(slot: int, settlement_id: int, ley_node_id: int) -> Dictionary:
	if not has_slot(slot):
		return {"ok": false, "error": "unregistered_slot"}
	if not settlements.has(settlement_id):
		return {"ok": false, "error": "unknown_settlement_id"}
	var sl: Dictionary = slots[slot]
	if int(sl["rank_index"]) < RANK_MAGISTER:
		return {
			"ok": false,
			"error": "rank_too_low",
			"required_rank": RANK_NAMES[RANK_MAGISTER],
			"actual_rank": String(sl["rank_name"]),
		}
	var lcheck := _check_ley_node_available(ley_node_id)
	if not bool(lcheck["ok"]):
		return lcheck
	var ln: Dictionary = lcheck["node"]

	current_tick += 1
	var cel := compute_celestial_resonance()
	var drain := _drain_ley_node(ln, TEMPEST_LEY_DRAIN_BPS)

	var setl: Dictionary = settlements[settlement_id]
	var is_coastal := bool(setl["coastal"])
	var prev_weather := "clear"
	var new_weather := "storm" if (is_coastal or int(cel["potency_bonus_bps"]) >= 2000) else "rain"
	var new_precip_bps := 9200 if new_weather == "storm" else 6800

	if weather_sim != null:
		prev_weather = weather_sim.weather_state
		var w_res := weather_sim.set_weather_override(
			new_weather,
			null,
			-1,
			240 if new_weather == "storm" else 135,
			-1,
			-99999,
			new_precip_bps
		)
		if bool(w_res.get("ok", false)):
			new_weather = String(weather_sim.weather_state)
			new_precip_bps = int(weather_sim.precipitation_bps)

	var bulletin_kind := "coastal_flood_warning" if is_coastal else "farmer_drought_relief"
	var bulletin_txt := ""
	if is_coastal:
		setl["flood_warning_count"] = int(setl["flood_warning_count"]) + 1
		bulletin_txt = "COASTAL FLOOD WARNING (%s): Tempest-calling ritual shifted sky %s -> %s (%d%% precip); harbor surges!" % [
			String(setl["name"]), prev_weather, new_weather, new_precip_bps / 100
		]
		_emit_notice_event(slot, "event.Flood", settlement_id, bulletin_txt, true)
	else:
		setl["drought_relief_count"] = int(setl["drought_relief_count"]) + 1
		setl["blight_hazard_bps"] = maxi(200, int(setl["blight_hazard_bps"]) - 1600)
		bulletin_txt = "CHRONICLE FARMER RELIEF (%s): Drought broken! Ritual shifted %s -> %s (%d%% precip), reviving parched fields." % [
			String(setl["name"]), prev_weather, new_weather, new_precip_bps / 100
		]
		_emit_notice_event(slot, "event.Harvest", settlement_id, bulletin_txt, true)
		_emit_notice_deed(slot, "Consecrate", settlement_id, bulletin_txt)

	weather_bulletins.append({
		"tick": current_tick,
		"slot": slot,
		"settlement_id": settlement_id,
		"settlement_name": String(setl["name"]),
		"kind": bulletin_kind,
		"prev_weather": prev_weather,
		"new_weather": new_weather,
		"precipitation_bps": new_precip_bps,
		"text": bulletin_txt,
	})

	sl["rituals_completed"] = int(sl["rituals_completed"]) + 1
	sl["tempests_called"] = int(sl["tempests_called"]) + 1
	var tempest_mastery := 55 if is_equal_approx(knob_learning_speed, 1.0) else maxi(1, int(round(55.0 * knob_learning_speed)))
	sl["mastery_points"] = int(sl["mastery_points"]) + tempest_mastery
	sl["command_seq"] = int(sl["command_seq"]) + 1

	var r_id := _record_ritual("CAST_TEMPEST_RAIN", slot, ley_node_id, settlement_id, cel, drain, {
		"prev_weather": prev_weather,
		"new_weather": new_weather,
		"precipitation_bps": new_precip_bps,
		"bulletin_kind": bulletin_kind,
	})

	command_history.append({
		"op": "academy_cast_tempest_rain",
		"slot": slot,
		"settlement_id": settlement_id,
		"ley_node_id": ley_node_id,
		"prev_weather": prev_weather,
		"new_weather": new_weather,
		"tick": current_tick,
	})
	return {
		"ok": true,
		"ritual_id": r_id,
		"prev_weather": prev_weather,
		"new_weather": new_weather,
		"precipitation_bps": new_precip_bps,
		"bulletin_kind": bulletin_kind,
		"bulletin_text": bulletin_txt,
		"ley_drain": drain,
		"celestial": cel,
	}


# ==============================================================================
# Command 4: `academy_cast_thermal_rite` — Live C++ MatterSim Solar Flare vs Frost-Ward Quench
# ==============================================================================

func cast_thermal_rite(slot: int, ley_node_id: int, mode: String, opts: Dictionary = {}) -> Dictionary:
	if not has_slot(slot):
		return {"ok": false, "error": "unregistered_slot"}
	var clean_mode := mode.strip_edges().to_lower()
	if not (clean_mode in ["solar_flare", "frost_ward"]):
		return {"ok": false, "error": "invalid_thermal_mode"}
	var sl: Dictionary = slots[slot]
	if int(sl["rank_index"]) < RANK_ACOLYTE:
		return {
			"ok": false,
			"error": "rank_too_low",
			"required_rank": RANK_NAMES[RANK_ACOLYTE],
			"actual_rank": String(sl["rank_name"]),
		}
	var lcheck := _check_ley_node_available(ley_node_id)
	if not bool(lcheck["ok"]):
		return lcheck
	var ln: Dictionary = lcheck["node"]

	current_tick += 1
	var cel := compute_celestial_resonance()
	var drain := _drain_ley_node(ln, THERMAL_LEY_DRAIN_BPS)
	var arena: M9SpellComposer.MatterArena = opts.get("arena", matter_arena)

	var peak_temp_dc := 6800 if clean_mode == "solar_flare" else -180
	var min_temp_dc := 180 if clean_mode == "solar_flare" else -260
	var fire_cells := 0
	var ice_cells := 0
	var matter_live := false

	if arena != null and arena.sim != null:
		matter_live = true
		var center: Vector3 = opts.get("center", Vector3(float(arena.arena_size.x) * 0.5, 3.0, float(arena.arena_size.z) * 0.5))
		var blame_id := clampi(slot + 1, 1, 255)
		arena.sim.call(&"set_op_blame", blame_id)
		var pot_mult := float(int(cel["total_potency_bps"])) / float(BPS_SCALE)

		if clean_mode == "solar_flare":
			# Invoke real C++ MatterSim solar/pyromancy brazier surge (>= 600°C)!
			var heat_delta := 780.0 * pot_mult
			arena.sim.call(&"add_heat", center, 4.5, heat_delta)
			var st := arena.step_ticks(12)
			peak_temp_dc = int(round(maxf(float(st["peak_temp_c"]), float(st["hottest"])) * 10.0))
			min_temp_dc = int(round(float(st["coldest"]) * 10.0))
			fire_cells = maxi(arena.peak_fire_cells, arena.count_material("fire"))
		else:
			# Invoke real C++ MatterSim frost-ward quench (< 0°C cooling suppression + water -> ice)!
			var ci := Vector3i(roundi(center.x), roundi(center.y), roundi(center.z))
			var id_fire := arena.mid("fire")
			for dy in range(-2, 5):
				for dz in range(-5, 6):
					for dx in range(-5, 6):
						var p := ci + Vector3i(dx, dy, dz)
						if not arena.inside_cell(p):
							continue
						if int(arena.sim.call(&"get_cell", p)) == id_fire:
							arena.sim.call(&"set_cell", p, 0, false)
						var cur_t := float(arena.sim.call(&"get_temperature", p))
						if cur_t > 120.0:
							arena.sim.call(&"set_temperature", p, 5.0)
			var chill_delta := -340.0 * pot_mult
			arena.sim.call(&"add_heat", center, 6.5, chill_delta)
			var frost_mat := arena.mid("frost_mist")
			if frost_mat > 0:
				arena.paint_sphere_air_only(center + Vector3(0.0, 1.0, 0.0), 2.5, frost_mat, blame_id)
			var st := arena.step_ticks(32)
			peak_temp_dc = int(round(float(st["hottest"]) * 10.0))
			min_temp_dc = int(round(minf(float(st["min_temp_c"]), float(st["coldest"])) * 10.0))
			fire_cells = arena.count_material("fire")
			ice_cells = arena.count_material("ice")

	sl["rituals_completed"] = int(sl["rituals_completed"]) + 1
	var thermal_mastery := 40 if is_equal_approx(knob_learning_speed, 1.0) else maxi(1, int(round(40.0 * knob_learning_speed)))
	sl["mastery_points"] = int(sl["mastery_points"]) + thermal_mastery
	sl["command_seq"] = int(sl["command_seq"]) + 1

	var r_id := _record_ritual("CAST_THERMAL_" + clean_mode.to_upper(), slot, ley_node_id, int(ln["settlement_id"]), cel, drain, {
		"mode": clean_mode,
		"matter_live": matter_live,
		"peak_temp_dc": peak_temp_dc,
		"min_temp_dc": min_temp_dc,
		"fire_cells": fire_cells,
		"ice_cells": ice_cells,
	})

	command_history.append({
		"op": "academy_cast_thermal_rite",
		"slot": slot,
		"ley_node_id": ley_node_id,
		"mode": clean_mode,
		"peak_temp_dc": peak_temp_dc,
		"min_temp_dc": min_temp_dc,
		"tick": current_tick,
	})
	return {
		"ok": true,
		"ritual_id": r_id,
		"mode": clean_mode,
		"matter_live": matter_live,
		"peak_temp_dc": peak_temp_dc,
		"min_temp_dc": min_temp_dc,
		"fire_cells": fire_cells,
		"ice_cells": ice_cells,
		"ley_drain": drain,
		"celestial": cel,
	}


# ==============================================================================
# Command 5: `academy_cast_forbidden_grimoire` (CAST_FORBIDDEN_GRIMOIRE)
#   — Eclipse Backlash + MatterSim Scorch + ReligionMythsSim Heresy Edict + Library Index Ban!
# ==============================================================================

func cast_forbidden_grimoire(slot: int, ley_node_id: int, grimoire_title: String, shielded: bool, opts: Dictionary = {}) -> Dictionary:
	if not has_slot(slot):
		return {"ok": false, "error": "unregistered_slot"}
	var clean_title := grimoire_title.strip_edges()
	if clean_title == "":
		return {"ok": false, "error": "empty_grimoire_title"}
	var lcheck := _check_ley_node_available(ley_node_id)
	if not bool(lcheck["ok"]):
		return lcheck
	var ln: Dictionary = lcheck["node"]

	current_tick += 1
	var sl: Dictionary = slots[slot]
	var cel := compute_celestial_resonance()
	var drain := _drain_ley_node(ln, FORBIDDEN_LEY_DRAIN_BPS)

	# Pure integer Arcane Backlash / Mana-Burn Risk computation
	var base_risk_bps := 3400
	var cel_risk_bps := int(cel["backlash_risk_bonus_bps"])
	var rank_mit_bps := int(sl["rank_index"]) * 700
	var shield_mit_bps := 5600 if shielded else 0
	var backlash_risk_bps := clampi(base_risk_bps + cel_risk_bps - rank_mit_bps - shield_mit_bps, 0, BPS_SCALE)

	# Unshielded Eclipse/Blood Moon or high-risk unshielded casting deterministically triggers Arcane Backlash!
	var backlash_roll := RealmRng.draw_int_range(world_seed, int(sl["person_id"]), RealmRng.STREAM_MAG_BACKLASH, current_tick, next_grimoire_seq, 0, BPS_SCALE - 1)
	var arcane_backlash_triggered := (not shielded) and (backlash_risk_bps >= 5000 or backlash_roll < backlash_risk_bps)
	var backlash_scorch_temp_dc := 0

	if arcane_backlash_triggered:
		sl["backlash_count"] = int(sl["backlash_count"]) + 1
		var burn_sev := clampi(2800 + int(cel["potency_bonus_bps"]) / 2, 2500, 8500)
		sl["mana_burn_severity_bps"] = clampi(int(sl["mana_burn_severity_bps"]) + burn_sev, 0, BPS_SCALE)
		if not ("ley_backlash" in (sl["active_injuries"] as Array)):
			(sl["active_injuries"] as Array).append("ley_backlash")
		# Real mana-burn thermal scorch in live C++ MatterSim when arena is attached!
		var arena: M9SpellComposer.MatterArena = opts.get("arena", matter_arena)
		if arena != null and arena.sim != null:
			var center: Vector3 = opts.get("center", Vector3(float(arena.arena_size.x) * 0.5, 3.0, float(arena.arena_size.z) * 0.5))
			arena.sim.call(&"set_op_blame", clampi(slot + 1, 1, 255))
			var scorch_heat := 760.0 * float(int(cel["total_potency_bps"])) / float(BPS_SCALE)
			arena.sim.call(&"add_heat", center, 4.5, scorch_heat)
			var st := arena.step_ticks(8)
			backlash_scorch_temp_dc = int(round(maxf(float(st["peak_temp_c"]), float(st["hottest"])) * 10.0))
		else:
			backlash_scorch_temp_dc = 5400

	# Bind the dark `$i64` Forbidden Grimoire into ItemLedger with real charge decay!
	var gid := _alloc_id64(GRIMOIRE_ID_TAG, slot, next_grimoire_seq)
	next_grimoire_seq += 1
	var potency_bps := clampi(6200 + int(cel["potency_bonus_bps"]), 6000, 14500)
	var setl_id := int(ln["settlement_id"])
	var setl_name := String(ln["settlement_name"])
	var ledger_item_id := _mint_arcane_item_into_ledger(
		slot,
		"arcane_forbidden_grimoire",
		clean_title,
		gid,
		{
			"kind": "forbidden_grimoire",
			"potency_bps": potency_bps,
			"charges_remaining": GRIMOIRE_MAX_CHARGES,
			"max_charges": GRIMOIRE_MAX_CHARGES,
			"conjunction": String(cel["conjunction_kind"]),
			"corrupted_by_backlash": arcane_backlash_triggered,
			"value_cp": 3100,
		},
		setl_name,
		"bound_forbidden_grimoire"
	)

	var grec := {
		"grimoire_id": gid,
		"ledger_item_id": ledger_item_id,
		"title": clean_title,
		"binder_slot": slot,
		"binder_name": String(sl["display_name"]),
		"ley_node_id": ley_node_id,
		"settlement_id": setl_id,
		"potency_bps": potency_bps,
		"max_charges": GRIMOIRE_MAX_CHARGES,
		"charges_remaining": GRIMOIRE_MAX_CHARGES,
		"depleted": false,
		"shielded": shielded,
		"backlash_triggered": arcane_backlash_triggered,
		"conjunction_kind": String(cel["conjunction_kind"]),
		"bound_tick": current_tick,
	}
	grimoires[gid] = grec
	(sl["grimoires_bound"] as Array).append(gid)
	sl["rituals_completed"] = int(sl["rituals_completed"]) + 1
	sl["command_seq"] = int(sl["command_seq"]) + 1

	# Orthodox Church Heresy Edict & Library Index Ban (provoked on orthodox watch or unshielded forbidden rite!)
	var under_watch := bool(ln.get("orthodox_watch", true))
	var heresy_warrant_issued := (knob_guild_politics > 0.0) and (under_watch or (not shielded))
	var warrant_id := 0
	var religion_accusation_id := 0
	var religion_verdict := ""
	var library_ban_edict_id := 0

	if heresy_warrant_issued:
		warrant_id = _alloc_id64(WARRANT_ID_TAG, slot, next_warrant_seq)
		next_warrant_seq += 1
		var faith_id := int(ln.get("orthodox_faith_id", 0))
		var faith_name := String(ln.get("orthodox_faith_name", "Solar Canon of Orthodoxy"))
		var charge := "Forbidden Void/Necromantic Grimoire Binding ('%s') during %s" % [clean_title, String(cel["conjunction_label"])]

		# Bridge directly into live ReligionMythsSim.accuse_heresy!
		if religion_sim != null and not religion_sim.faiths.is_empty():
			if faith_id == 0 or not religion_sim.faiths.has(faith_id):
				faith_id = _sorted_int_keys(religion_sim.faiths)[0]
			faith_name = String((religion_sim.faiths[faith_id] as Dictionary).get("name", faith_name))
			if not religion_sim.has_slot(slot):
				religion_sim.register_slot(slot)
			var acc_r := religion_sim.accuse_heresy(
				slot,
				faith_id,
				int(sl["person_id"]),
				setl_id,
				charge,
				String(sl["display_name"]),
				92
			)
			if bool(acc_r.get("ok", false)):
				religion_accusation_id = int(acc_r["accusation_id"])
				religion_verdict = String(acc_r["verdict"])

		# Bridge directly into live LibraryPressSim Index of Forbidden Books!
		if library_sim != null:
			if not library_sim.has_slot(slot):
				library_sim.register_slot(slot, String(sl["display_name"]), "Rogue Hedge-Mage", "hearthfolk", 2000, int(sl["person_id"]))
			var comp_r := library_sim.compose_treatise(slot, "alchemical_treatise", clean_title)
			if bool(comp_r.get("ok", false)):
				var lib_bid := int(comp_r["book_id"])
				var ban_r := library_sim.ban_pamphlet(slot, lib_bid, "Orthodox Heresy Edict: Forbidden Void Grimoire")
				if bool(ban_r.get("ok", false)):
					library_ban_edict_id = int(ban_r["edict_id"])

		sl["heresy_branded"] = true
		var infamy_delta := 3800 if is_equal_approx(knob_guild_politics, 1.0) else clampi(int(round(3800.0 * knob_guild_politics)), 0, BPS_SCALE)
		var pat_loss := 2500 if is_equal_approx(knob_guild_politics, 1.0) else clampi(int(round(2500.0 * knob_guild_politics)), 0, BPS_SCALE)
		sl["heresy_infamy_bps"] = clampi(int(sl["heresy_infamy_bps"]) + infamy_delta, 0, BPS_SCALE)
		sl["heresy_warrants_count"] = int(sl["heresy_warrants_count"]) + 1
		sl["royal_patronage_bps"] = maxi(0, int(sl["royal_patronage_bps"]) - pat_loss)
		(sl["warrant_ids"] as Array).append(warrant_id)

		var wrec := {
			"warrant_id": warrant_id,
			"slot": slot,
			"accused_name": String(sl["display_name"]),
			"person_id": int(sl["person_id"]),
			"settlement_id": setl_id,
			"settlement_name": setl_name,
			"grimoire_id": gid,
			"grimoire_title": clean_title,
			"faith_id": faith_id,
			"faith_name": faith_name,
			"religion_accusation_id": religion_accusation_id,
			"religion_verdict": religion_verdict if religion_verdict != "" else "inquisition_trial",
			"library_ban_edict_id": library_ban_edict_id,
			"charge": charge,
			"tick": current_tick,
		}
		heresy_warrants.append(wrec)

		var bull_txt := "HERESY WARRANT (%s): %s branded heretic for '%s' (%s)%s." % [
			faith_name,
			String(sl["display_name"]),
			clean_title,
			String(wrec["religion_verdict"]),
			" — ARCANE BACKLASH SCORCH!" if arcane_backlash_triggered else ""
		]
		_emit_notice_deed(slot, "IllegalCasting", setl_id, bull_txt)
		_emit_notice_event(slot, "event.WitchTrial", setl_id, bull_txt, true)

	var warning_flags: Array[String] = []
	if arcane_backlash_triggered:
		warning_flags.append("arcane_backlash_triggered")
	if heresy_warrant_issued:
		warning_flags.append("heresy_warrant_issued")

	var r_id := _record_ritual("CAST_FORBIDDEN_GRIMOIRE", slot, ley_node_id, setl_id, cel, drain, {
		"grimoire_id": gid,
		"ledger_item_id": ledger_item_id,
		"shielded": shielded,
		"backlash_risk_bps": backlash_risk_bps,
		"arcane_backlash_triggered": arcane_backlash_triggered,
		"backlash_scorch_temp_dc": backlash_scorch_temp_dc,
		"heresy_warrant_issued": heresy_warrant_issued,
		"warrant_id": warrant_id,
		"religion_accusation_id": religion_accusation_id,
		"library_ban_edict_id": library_ban_edict_id,
	})

	command_history.append({
		"op": "academy_cast_forbidden_grimoire",
		"slot": slot,
		"ley_node_id": ley_node_id,
		"grimoire_id": gid,
		"shielded": shielded,
		"backlash": arcane_backlash_triggered,
		"heresy_warrant": heresy_warrant_issued,
		"tick": current_tick,
	})
	return {
		"ok": true,
		"ritual_id": r_id,
		"grimoire_id": gid,
		"ledger_item_id": ledger_item_id,
		"potency_bps": potency_bps,
		"backlash_risk_bps": backlash_risk_bps,
		"arcane_backlash_triggered": arcane_backlash_triggered,
		"backlash_scorch_temp_dc": backlash_scorch_temp_dc,
		"ley_backlash_injury": arcane_backlash_triggered,
		"heresy_warrant_issued": heresy_warrant_issued,
		"warrant_id": warrant_id,
		"religion_accusation_id": religion_accusation_id,
		"religion_verdict": religion_verdict,
		"library_ban_edict_id": library_ban_edict_id,
		"warning_flags": warning_flags,
		"ley_drain": drain,
		"celestial": cel,
		"grimoire": grec.duplicate(true),
	}


## Consumes 1 real charge from a Bound Forbidden Grimoire, decaying until depleted!
func consume_grimoire_charge(slot: int, grimoire_id: int) -> Dictionary:
	if not has_slot(slot):
		return {"ok": false, "error": "unregistered_slot"}
	if not grimoires.has(grimoire_id):
		return {"ok": false, "error": "unknown_grimoire_id"}
	var g: Dictionary = grimoires[grimoire_id]
	if bool(g["depleted"]) or int(g["charges_remaining"]) <= 0:
		return {"ok": false, "error": "grimoire_depleted", "grimoire_id": grimoire_id}

	current_tick += 1
	var rem := int(g["charges_remaining"]) - 1
	g["charges_remaining"] = rem
	g["depleted"] = (rem <= 0)

	var ledger_iid := int(g.get("ledger_item_id", 0))
	if item_ledger != null and ledger_iid > 0 and item_ledger.is_slot_active(slot):
		var item: ItemModel = item_ledger.get_item(slot, ledger_iid)
		if item != null:
			var sl: Dictionary = slots[slot]
			item.record_event(
				"grimoire_invoked",
				maxi(current_tick, item_ledger.current_tick),
				current_year,
				int(sl["person_id"]),
				String(sl["display_name"]),
				"Scriptorium",
				"Invoked '%s' (%d/%d charges remaining)" % [String(g["title"]), rem, int(g["max_charges"])]
			)
	return {
		"ok": true,
		"grimoire_id": grimoire_id,
		"charges_remaining": rem,
		"depleted": bool(g["depleted"]),
	}


# ==============================================================================
# CommandOps / CommandBus Dispatch
# ==============================================================================

func submit_command(slot: int, op: StringName, args: Dictionary = {}) -> Dictionary:
	if not has_slot(slot):
		return {"ok": false, "error": "unregistered_slot"}
	var err := CommandOps.check_args(op, args)
	if err != "":
		return {"ok": false, "error": err}
	match op:
		&"academy_defend_thesis":
			return defend_thesis(slot, String(args["college_id"]), String(args["thesis_title"]))
		&"academy_cast_city_ward":
			return cast_city_ward(slot, int(args["settlement_id"]), int(args["ley_node_id"]))
		&"academy_cast_tempest_rain":
			return cast_tempest_rain(slot, int(args["settlement_id"]), int(args["ley_node_id"]))
		&"academy_cast_thermal_rite":
			return cast_thermal_rite(slot, int(args["ley_node_id"]), String(args["mode"]), args.get("opts", {}) as Dictionary)
		&"academy_cast_forbidden_grimoire":
			return cast_forbidden_grimoire(slot, int(args["ley_node_id"]), String(args["grimoire_title"]), bool(args["shielded"]), args.get("opts", {}) as Dictionary)
		_:
			return {"ok": false, "error": "unsupported_academy_op:%s" % String(op)}


func execute_command(cmd: GameCommand) -> Dictionary:
	if cmd == null:
		return {"ok": false, "error": "null_command"}
	return submit_command(cmd.slot, cmd.op, cmd.args)


# ==============================================================================
# Read-Only Query Helpers
# ==============================================================================

func list_colleges() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for ck: String in COLLEGE_ORDER:
		if colleges.has(ck):
			out.append((colleges[ck] as Dictionary).duplicate(true))
	return out


func list_ley_nodes() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for nid: int in _sorted_int_keys(ley_nodes):
		out.append((ley_nodes[nid] as Dictionary).duplicate(true))
	return out


func list_wardstones() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for wid: int in _sorted_int_keys(wardstones):
		out.append((wardstones[wid] as Dictionary).duplicate(true))
	return out


func list_grimoires() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for gid: int in _sorted_int_keys(grimoires):
		out.append((grimoires[gid] as Dictionary).duplicate(true))
	return out


func get_ley_node(ley_node_id: int) -> Dictionary:
	if not ley_nodes.has(ley_node_id):
		return {}
	return (ley_nodes[ley_node_id] as Dictionary).duplicate(true)


func get_settlement_state(settlement_id: int) -> Dictionary:
	if not settlements.has(settlement_id):
		return {}
	return (settlements[settlement_id] as Dictionary).duplicate(true)


# ==============================================================================
# Internal Helpers (ItemLedger Promoted $i64 Minting & NoticeFeed Bridging)
# ==============================================================================

func _record_ritual(
	kind: String,
	slot: int,
	ley_node_id: int,
	settlement_id: int,
	cel: Dictionary,
	drain: Dictionary,
	extra: Dictionary
) -> int:
	var rid := _alloc_id64(RITUAL_ID_TAG, slot, next_ritual_seq)
	next_ritual_seq += 1
	var rec := {
		"ritual_id": rid,
		"kind": kind,
		"slot": slot,
		"ley_node_id": ley_node_id,
		"settlement_id": settlement_id,
		"tick": current_tick,
		"conjunction_kind": String(cel["conjunction_kind"]),
		"potency_bonus_bps": int(cel["potency_bonus_bps"]),
		"flux_after_bps": int(drain["flux_after_bps"]),
		"dead_zone": bool(drain["dead_zone"]),
	}
	for k in extra.keys():
		rec[k] = extra[k]
	ritual_log.append(rec)
	return rid


func _mint_arcane_item_into_ledger(
	slot: int,
	loot_id: String,
	display_name: String,
	arcane_id: int,
	meta: Dictionary,
	place_name: String,
	promotion_reason: String
) -> int:
	if item_ledger == null or not item_ledger.is_slot_active(slot):
		return 0
	var sl: Dictionary = slots[slot]
	var ldst: Dictionary = item_ledger.slot_state(slot)
	var ledger_item_id: int = item_ledger._alloc_item_id(slot)
	var loot_row := {
		"display_name": display_name,
		"arcane_id": arcane_id,
		"tags": ["arcane", String(meta.get("kind", "artifact"))],
		"uses": ["ward", "ritual", "archive"],
		"doc": "%s — inscribed at %s" % [display_name, place_name],
		"value": float(int(meta.get("value_cp", 2000))),
	}
	for k in meta.keys():
		loot_row[k] = meta[k]

	var item := ItemModel.create_loot_unique(ledger_item_id, loot_id, loot_row, {
		"world_seed": world_seed,
		"maker_id": int(sl["person_id"]),
		"maker_name": String(sl["display_name"]),
		"origin_settlement": place_name,
		"display_name": display_name,
		"weight_kg": 1.40,
		"volume_l": 0.95,
		"year": current_year,
		"tick": maxi(current_tick, item_ledger.current_tick),
		"owner_of_record": int(sl["person_id"]),
		"holder_id": int(sl["person_id"]),
		"looter_name": String(sl["display_name"]),
		"found_place": place_name,
	})
	item.promote(
		promotion_reason,
		maxi(current_tick, item_ledger.current_tick),
		current_year,
		int(sl["person_id"]),
		String(sl["display_name"]),
		place_name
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
		"event_id": (0x28 << 56) | _notice_seq,
		"settlement_id": settlement_id,
		"player_settlement_id": settlement_id,
		"in_settlement": true,
		"tick": current_tick,
		"now_ms": (current_tick + _notice_seq * 6) * 1000,
		"importance": 0.86,
		"player_caused": player_caused,
		"is_actor": true,
		"toast_when_override": true,
		"text": text,
	})
	return String(res.get("routed", "failed"))


func _emit_notice_deed(slot: int, deed_kind: String, settlement_id: int, text: String, extra: Dictionary = {}) -> String:
	if notice_feed == null or not notice_feed.has_slot(slot):
		return "no_feed"
	_notice_seq += 1
	var ctx := {
		"event_id": (0x29 << 56) | _notice_seq,
		"settlement_id": settlement_id,
		"player_settlement_id": settlement_id,
		"in_settlement": true,
		"tick": current_tick,
		"now_ms": (current_tick + _notice_seq * 6) * 1000,
		"importance": 0.84,
		"player_caused": true,
		"is_actor": true,
		"witnessed": true,
		"acted_on": true,
		"toast_when_override": true,
		"text": text,
	}
	for k in extra.keys():
		ctx[k] = extra[k]
	var res := notice_feed.push_deed(slot, deed_kind, ctx)
	return String(res.get("routed", "failed"))


# ==============================================================================
# Deterministic Hashing & Lossless `$i64` Persistence (Format-3 `.rlmsav`)
# ==============================================================================

func state_hash() -> String:
	return RealmRng.hash_variant(export_state_dict(false))


## Lossless `$i64`-safe state export (ZERO var_to_bytes, ZERO to_dict/from_dict).
func export_state_dict(include_checksum := true) -> Dictionary:
	var setl_out: Array = []
	for sid: int in _sorted_int_keys(settlements):
		setl_out.append((settlements[sid] as Dictionary).duplicate(true))

	var realm_out: Array = []
	for rid: int in _sorted_int_keys(realms):
		realm_out.append((realms[rid] as Dictionary).duplicate(true))

	var col_out: Array = []
	for ck: String in COLLEGE_ORDER:
		if colleges.has(ck):
			col_out.append((colleges[ck] as Dictionary).duplicate(true))

	var ley_out: Array = []
	for nid: int in _sorted_int_keys(ley_nodes):
		ley_out.append((ley_nodes[nid] as Dictionary).duplicate(true))

	var ward_out: Array = []
	for wid: int in _sorted_int_keys(wardstones):
		ward_out.append((wardstones[wid] as Dictionary).duplicate(true))

	var grim_out: Array = []
	for gid: int in _sorted_int_keys(grimoires):
		grim_out.append((grimoires[gid] as Dictionary).duplicate(true))

	var slots_out: Dictionary = {}
	for sl: int in _sorted_int_keys(slots):
		slots_out[str(sl)] = (slots[sl] as Dictionary).duplicate(true)

	var body := {
		"format": SCHEMA_FORMAT,
		"schema_version": SCHEMA_VERSION,
		"world_seed": world_seed,
		"current_tick": current_tick,
		"current_year": current_year,
		"chronicle_bound": chronicle_bound,
		"chronicle_state_hash": chronicle_state_hash,
		"next_ley_seq": next_ley_seq,
		"next_ward_seq": next_ward_seq,
		"next_grimoire_seq": next_grimoire_seq,
		"next_ritual_seq": next_ritual_seq,
		"next_warrant_seq": next_warrant_seq,
		"notice_seq": _notice_seq,
		"knob_guild_politics_milli": clampi(int(round(knob_guild_politics * 1000.0)), 0, 3000),
		"knob_ley_density_milli": clampi(int(round(knob_ley_density * 1000.0)), 0, 3000),
		"knob_prevalence": knob_prevalence,
		"knob_learning_speed_milli": clampi(int(round(knob_learning_speed * 1000.0)), 250, 4000),
		"knob_lore_density_milli": clampi(int(round(knob_lore_density * 1000.0)), 0, 3000),
		"settlements": setl_out,
		"realms": realm_out,
		"colleges": col_out,
		"ley_nodes": ley_out,
		"wardstones": ward_out,
		"grimoires": grim_out,
		"ritual_log": ritual_log.duplicate(true),
		"heresy_warrants": heresy_warrants.duplicate(true),
		"weather_bulletins": weather_bulletins.duplicate(true),
		"command_history": command_history.duplicate(true),
		"slots": slots_out,
	}
	if include_checksum:
		body["checksum_sha256"] = RealmRng.hash_variant(body)
	return body


## Atomically restores `ArcaneAcademySim` state from `export_state_dict()`, rejecting tampered snapshots!
func import_state_dict(snap: Variant, require_checksum := true) -> Dictionary:
	if not (snap is Dictionary):
		return {"ok": false, "error": "snapshot_not_dict"}
	var d: Dictionary = (snap as Dictionary).duplicate(true)
	if String(d.get("format", "")) != SCHEMA_FORMAT:
		return {"ok": false, "error": "invalid_academy_sim_format"}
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

	if not (d.get("settlements") is Array) or not (d.get("colleges") is Array) or not (d.get("ley_nodes") is Array) or not (d.get("slots") is Dictionary):
		return {"ok": false, "error": "missing_required_tables"}

	var new_setls: Dictionary = {}
	for sv in (d["settlements"] as Array):
		if not (sv is Dictionary):
			return {"ok": false, "error": "invalid_settlement_row"}
		var sd: Dictionary = (sv as Dictionary).duplicate(true)
		new_setls[int(sd["id"])] = sd

	var new_realms: Dictionary = {}
	for rv in (d.get("realms", []) as Array):
		if rv is Dictionary:
			var rd: Dictionary = (rv as Dictionary).duplicate(true)
			new_realms[int(rd["id"])] = rd

	var new_cols: Dictionary = {}
	for cv in (d["colleges"] as Array):
		if not (cv is Dictionary):
			return {"ok": false, "error": "invalid_college_row"}
		var cd: Dictionary = (cv as Dictionary).duplicate(true)
		new_cols[String(cd["key"])] = cd

	var new_leys: Dictionary = {}
	for lv in (d["ley_nodes"] as Array):
		if not (lv is Dictionary):
			return {"ok": false, "error": "invalid_ley_node_row"}
		var ld: Dictionary = (lv as Dictionary).duplicate(true)
		new_leys[int(ld["ley_node_id"])] = ld

	var new_wards: Dictionary = {}
	for wv in (d.get("wardstones", []) as Array):
		if not (wv is Dictionary):
			return {"ok": false, "error": "invalid_wardstone_row"}
		var wd: Dictionary = (wv as Dictionary).duplicate(true)
		new_wards[int(wd["wardstone_id"])] = wd

	var new_grims: Dictionary = {}
	for gv in (d.get("grimoires", []) as Array):
		if not (gv is Dictionary):
			return {"ok": false, "error": "invalid_grimoire_row"}
		var gd: Dictionary = (gv as Dictionary).duplicate(true)
		new_grims[int(gd["grimoire_id"])] = gd

	var new_slots: Dictionary = {}
	for sk in (d["slots"] as Dictionary).keys():
		var sks := String(sk).strip_edges()
		if not sks.is_valid_int():
			return {"ok": false, "error": "invalid_slot_key:%s" % sks}
		var sl := sks.to_int()
		if not is_valid_slot(sl):
			return {"ok": false, "error": "slot_out_of_range:%d" % sl}
		var sv: Variant = (d["slots"] as Dictionary)[sk]
		if not (sv is Dictionary):
			return {"ok": false, "error": "invalid_slot_record:%d" % sl}
		new_slots[sl] = (sv as Dictionary).duplicate(true)

	var new_rits: Array[Dictionary] = []
	for rv in (d.get("ritual_log", []) as Array):
		if rv is Dictionary:
			new_rits.append((rv as Dictionary).duplicate(true))

	var new_wars: Array[Dictionary] = []
	for wv in (d.get("heresy_warrants", []) as Array):
		if wv is Dictionary:
			new_wars.append((wv as Dictionary).duplicate(true))

	var new_buls: Array[Dictionary] = []
	for bv in (d.get("weather_bulletins", []) as Array):
		if bv is Dictionary:
			new_buls.append((bv as Dictionary).duplicate(true))

	var new_hist: Array[Dictionary] = []
	for hv in (d.get("command_history", []) as Array):
		if hv is Dictionary:
			new_hist.append((hv as Dictionary).duplicate(true))

	# Atomic commit
	world_seed = int(d.get("world_seed", 1))
	current_tick = maxi(0, int(d.get("current_tick", 0)))
	current_year = maxi(1, int(d.get("current_year", 100)))
	chronicle_bound = bool(d.get("chronicle_bound", false))
	chronicle_state_hash = String(d.get("chronicle_state_hash", ""))
	next_ley_seq = maxi(1, int(d.get("next_ley_seq", 1)))
	next_ward_seq = maxi(1, int(d.get("next_ward_seq", 1)))
	next_grimoire_seq = maxi(1, int(d.get("next_grimoire_seq", 1)))
	next_ritual_seq = maxi(1, int(d.get("next_ritual_seq", 1)))
	next_warrant_seq = maxi(1, int(d.get("next_warrant_seq", 1)))
	_notice_seq = maxi(1, int(d.get("notice_seq", 1)))
	knob_guild_politics = clampf(float(int(d.get("knob_guild_politics_milli", 1000))) / 1000.0, 0.0, 3.0)
	knob_ley_density = clampf(float(int(d.get("knob_ley_density_milli", 1000))) / 1000.0, 0.0, 3.0)
	var imp_prev := String(d.get("knob_prevalence", "common")).strip_edges().to_lower()
	knob_prevalence = imp_prev if PREVALENCE_SCALE.has(imp_prev) else "common"
	knob_prevalence_mult = float(PREVALENCE_SCALE[knob_prevalence])
	knob_learning_speed = clampf(float(int(d.get("knob_learning_speed_milli", 1000))) / 1000.0, 0.25, 4.0)
	knob_lore_density = clampf(float(int(d.get("knob_lore_density_milli", 1000))) / 1000.0, 0.0, 3.0)
	settlements = new_setls
	realms = new_realms
	colleges = new_cols
	ley_nodes = new_leys
	wardstones = new_wards
	grimoires = new_grims
	ritual_log = new_rits
	heresy_warrants = new_wars
	weather_bulletins = new_buls
	command_history = new_hist
	slots = new_slots
	return {"ok": true, "state_hash": state_hash()}


## Packs this `ArcaneAcademySim` into a canonical `SaveGame` Format-3 `.rlmsav` binary envelope
## (`KNOB`, `PSLT`, `PROG` mixed sectioned chunk with shared section 255 + per-slot sections, `END_`).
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
		"game_build": "realmgdx-arcane-academy",
		"schema_version": SCHEMA_VERSION,
		"knob_table": "default",
		"journal_cursor": command_history.size(),
		"player_slot_count": max_slot + 1,
		"state_hash": RealmRng.hash_string(state_hash()),
		"save_kind": SaveGame.SAVE_KIND_MANUAL,
		"label": "arcane_academy_leyline_state",
	}

	var prog_sections: Array = []
	prog_sections.append(SaveGame.slot_section(SaveGame.SHARED_SECTION, export_state_dict(true), 1))
	for s: int in slots_clean:
		prog_sections.append(SaveGame.slot_section(s, get_slot_state(s), 1))

	var chunks: Array = [
		SaveGame.make_chunk("KNOB", PackedByteArray(), 2, SaveGame.F_CONTRACT),
		SaveGame.make_chunk("PSLT", SaveGame.pslt_payload(slots_clean), 1, SaveGame.F_CONTRACT),
		SaveGame.make_sectioned_chunk("PROG", prog_sections, 1, SaveGame.F_OPTIONAL),
	]
	return SaveGame.build_envelope(header, chunks)


## Unpacks & restores an `ArcaneAcademySim` from a `SaveGame` Format-3 `.rlmsav` binary envelope.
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
	if not by_tag.has("PROG"):
		return {"ok": false, "error": "missing_PROG_chunk"}
	var prog_ch: Dictionary = by_tag["PROG"]
	var decoded: Dictionary = prog_ch.get("decoded_sections", {})
	var shared_key := str(SaveGame.SHARED_SECTION)
	if not decoded.has(shared_key):
		return {"ok": false, "error": "missing_PROG_shared_section_255"}

	var shared_dict: Variant = decoded[shared_key]
	var wseed := int((shared_dict as Dictionary).get("world_seed", 1)) if (shared_dict is Dictionary) else 1
	var sim := ArcaneAcademySim.new(wseed)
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
